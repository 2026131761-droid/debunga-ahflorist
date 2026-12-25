package servlet;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;

import dao.CartDAO;
import dao.CustomerDAO;
import dao.OrderDAO;
import dao.OrderException;
import dao.VoucherDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.CartItem;
import model.Customer;
import model.Order;
import model.Voucher;
import util.CheckoutHelper;
import util.DeliveryRules;

@WebServlet("/CheckoutServlet")
public class CheckoutServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final CustomerDAO customerDAO = new CustomerDAO();
    private final OrderDAO orderDAO = new OrderDAO();
    private final CartDAO cartDAO = new CartDAO();
    private final VoucherDAO voucherDAO = new VoucherDAO();

    private boolean isCustomer(HttpSession session) {
        return session != null && "customer".equals(session.getAttribute("userRole"));
    }

    private void clearPayment(HttpSession session) {
        session.removeAttribute("payMethod");
        session.removeAttribute("payRef");
        session.removeAttribute("payAmount");
    }

    private void clearVoucher(HttpSession session) {
        session.removeAttribute("appliedVoucher");
        session.removeAttribute("discountAmount");
    }

    // Kira nilai diskaun berdasarkan jenis (FIXED atau PERCENT)
    private double calcDiscount(Voucher v, double subtotal) {
        if (v == null || v.getDiscountValue() == null) return 0.0;
        double disc;
        if ("PERCENT".equalsIgnoreCase(v.getDiscountType())) {
            disc = subtotal * (v.getDiscountValue().doubleValue() / 100.0);
        } else {
            disc = v.getDiscountValue().doubleValue();
        }
        // Diskaun tidak boleh melebihi subtotal
        if (disc > subtotal) disc = subtotal;
        return BigDecimal.valueOf(disc).setScale(2, RoundingMode.HALF_UP).doubleValue();
    }

    // Papar halaman payment
    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (!isCustomer(session)) {
            response.sendRedirect("cust_login.jsp");
            return;
        }

        try {
            String custID = (String) session.getAttribute("userID");
            List<CartItem> items = CheckoutHelper.selectedItems(session);
            if (items.isEmpty()) {
                response.sendRedirect("CartServlet");
                return;
            }

            Customer customer = customerDAO.findById(custID);
            if (customer == null) {
                response.sendRedirect("cust_login.jsp");
                return;
            }

            DeliveryRules.Delivery d = (DeliveryRules.Delivery) session.getAttribute("delivery");
            double subtotal = CheckoutHelper.subtotal(items);

            // Semak voucher aktif & status first order
            boolean isFirstOrder = voucherDAO.isFirstOrder(custID);
            List<Voucher> availableVouchers = voucherDAO.findActiveForCustomer(isFirstOrder);

            // Ambil voucher yang sedang dipakai dalam session (jika ada)
            Voucher appliedVoucher = (Voucher) session.getAttribute("appliedVoucher");
            double discount = 0.0;
            if (appliedVoucher != null) {
                double minS = appliedVoucher.getMinSpend() != null
                        ? appliedVoucher.getMinSpend().doubleValue() : 0.0;
                if (subtotal < minS) {
                    clearVoucher(session);
                    appliedVoucher = null;
                } else {
                    discount = calcDiscount(appliedVoucher, subtotal);
                    session.setAttribute("discountAmount", discount);
                }
            }

            double deliveryFee = (d == null ? 0 : d.fee);
            double total = subtotal - discount + deliveryFee;
            if (total < 0) total = 0;

            // Bayaran dah dibuat tapi jumlah berubah? Minta bayar semula.
            Double paidAmount = (Double) session.getAttribute("payAmount");
            if (paidAmount != null && (d == null || Math.abs(paidAmount - total) > 0.005)) {
                clearPayment(session);
            }

            LocalDateTime now = LocalDateTime.now(DeliveryRules.ZONE);

            request.setAttribute("items", items);
            request.setAttribute("subtotal", subtotal);
            request.setAttribute("discount", discount);
            request.setAttribute("appliedVoucher", appliedVoucher);
            request.setAttribute("availableVouchers", availableVouchers);
            request.setAttribute("isFirstOrder", isFirstOrder);
            request.setAttribute("total", total);
            request.setAttribute("customer", customer);
            request.setAttribute("paid", session.getAttribute("payMethod") != null);
            request.setAttribute("payMethod", session.getAttribute("payMethod"));
            request.setAttribute("today", now.toLocalDate().toString());
            request.setAttribute("earliest", DeliveryRules.earliestDelivery(now).toString());
            request.getRequestDispatcher("cust_payment.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            throw new ServletException("Could not load checkout: " + e.getMessage(), e);
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession(false);
        if (!isCustomer(session)) {
            response.sendRedirect("cust_login.jsp");
            return;
        }

        String action = request.getParameter("action");
        if ("delivery".equals(action)) {
            saveDelivery(request, response, session);
            return;
        }
        if ("applyVoucher".equals(action)) {
            applyVoucher(request, response, session);
            return;
        }
        if ("removeVoucher".equals(action)) {
            clearVoucher(session);
            clearPayment(session);
            session.setAttribute("flashOk", "Voucher removed.");
            response.sendRedirect("CheckoutServlet");
            return;
        }
        if ("place".equals(action)) {
            placeOrder(request, response, session);
            return;
        }

        // Datang dari cart: simpan item yang dipilih, lepas tu papar halaman payment
        String[] ids = request.getParameterValues("prodID");
        if (ids == null || ids.length == 0) {
            response.sendRedirect("CartServlet");
            return;
        }
        session.setAttribute("checkoutIDs", new ArrayList<>(Arrays.asList(ids)));
        session.removeAttribute("delivery");
        clearVoucher(session);
        clearPayment(session);
        response.sendRedirect("CheckoutServlet");
    }

    // Semak & apply kod voucher
    private void applyVoucher(HttpServletRequest request, HttpServletResponse response, HttpSession session)
            throws IOException {

        String code = trim(request.getParameter("voucherCode")).toUpperCase();
        if (code.isEmpty()) {
            fail(session, response, "Please enter a voucher code.");
            return;
        }

        try {
            String custID = (String) session.getAttribute("userID");
            List<CartItem> items = CheckoutHelper.selectedItems(session);
            if (items.isEmpty()) {
                response.sendRedirect("CartServlet");
                return;
            }
            double subtotal = CheckoutHelper.subtotal(items);

            Voucher v = voucherDAO.findByCode(code);
            if (v == null || !v.isActive()) {
                fail(session, response, "Invalid or inactive voucher code.");
                return;
            }

            if (v.getExpiryDate() != null && v.getExpiryDate().toLocalDate().isBefore(LocalDate.now(DeliveryRules.ZONE))) {
                fail(session, response, "This voucher has expired.");
                return;
            }

            if ("WELCOME5".equalsIgnoreCase(v.getCode()) && !voucherDAO.isFirstOrder(custID)) {
                fail(session, response, "Voucher WELCOME5 is only valid for first-time purchases.");
                return;
            }

            if ("PETALPERK".equalsIgnoreCase(v.getCode())) {
                fail(session, response, "Voucher PETALPERK is strictly for staff accounts.");
                return;
            }

            double minSpend = v.getMinSpend() != null ? v.getMinSpend().doubleValue() : 0.0;
            if (subtotal < minSpend) {
                fail(session, response, String.format("Minimum spend of RM %.2f is required for %s.", minSpend, v.getCode()));
                return;
            }

            double discount = calcDiscount(v, subtotal);
            session.setAttribute("appliedVoucher", v);
            session.setAttribute("discountAmount", discount);
            clearPayment(session); // jumlah berubah, minta bayar semula

            session.setAttribute("flashOk", String.format("Voucher %s applied (-RM %.2f)!", v.getCode(), discount));
            response.sendRedirect("CheckoutServlet");

        } catch (SQLException e) {
            e.printStackTrace();
            fail(session, response, "Could not apply voucher: " + e.getMessage());
        }
    }

    // Semak dan simpan pilihan delivery / post
    private void saveDelivery(HttpServletRequest request, HttpServletResponse response, HttpSession session)
            throws IOException {

        DeliveryRules.Delivery d = new DeliveryRules.Delivery();
        d.method  = trim(request.getParameter("shipMethod"));
        d.address = trim(request.getParameter("address"));
        d.message = trim(request.getParameter("message"));
        d.time    = request.getParameter("reqTime");
        try {
            d.date = LocalDate.parse(trim(request.getParameter("reqDate")));
        } catch (DateTimeParseException e) {
            d.date = null;
        }

        String error = DeliveryRules.check(d);
        if (error != null) {
            session.removeAttribute("delivery");
            fail(session, response, error);
            return;
        }
        session.setAttribute("delivery", d);
        response.sendRedirect("CheckoutServlet");
    }

    private void placeOrder(HttpServletRequest request, HttpServletResponse response, HttpSession session)
            throws ServletException, IOException {

        try {
            List<CartItem> items = CheckoutHelper.selectedItems(session);
            if (items.isEmpty()) {
                response.sendRedirect("CartServlet");
                return;
            }

            DeliveryRules.Delivery d = (DeliveryRules.Delivery) session.getAttribute("delivery");
            if (d == null) {
                fail(session, response, "Please confirm your delivery details first.");
                return;
            }

            String payMethod = (String) session.getAttribute("payMethod");
            String payRef    = (String) session.getAttribute("payRef");
            Double payAmount = (Double) session.getAttribute("payAmount");
            if (payMethod == null || payRef == null || payAmount == null) {
                fail(session, response, "Please complete the payment first.");
                return;
            }

            Voucher appliedVoucher = (Voucher) session.getAttribute("appliedVoucher");
            String voucherCode = (appliedVoucher != null) ? appliedVoucher.getCode() : null;
            Double discObj = (Double) session.getAttribute("discountAmount");
            double discountAmount = (discObj != null) ? discObj : 0.0;

            Order order;
            try {
                order = orderDAO.placeOrder((String) session.getAttribute("userID"), items,
                        payMethod, payRef, payAmount, d, voucherCode, discountAmount);
            } catch (OrderException e) {
                if (e.isResetPayment()) clearPayment(session);
                fail(session, response, e.getMessage());
                return;
            }

            @SuppressWarnings("unchecked")
            Map<String, Integer> cart = (Map<String, Integer>) session.getAttribute("cart");
            for (CartItem ci : items) {
                String prodID = ci.getProduct().getProdID();
                if (cart != null) cart.remove(prodID);
                try {
                    cartDAO.remove((String) session.getAttribute("userID"), prodID);
                } catch (SQLException e) {
                    e.printStackTrace();   // order dah berjaya, jangan gagalkan
                }
            }
            session.removeAttribute("checkoutIDs");
            session.removeAttribute("delivery");
            clearVoucher(session);
            clearPayment(session);

            session.setAttribute("lastOrder", order);
            response.sendRedirect("cust_orderSuccess.jsp");

        } catch (SQLException e) {
            e.printStackTrace();
            fail(session, response, "Could not place the order: " + e.getMessage());
        }
    }

    private void fail(HttpSession session, HttpServletResponse response, String msg) throws IOException {
        session.setAttribute("flashError", msg);
        response.sendRedirect("CheckoutServlet");
    }

    private String trim(String s) {
        return (s == null) ? "" : s.trim();
    }
}