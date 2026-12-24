package servlet;

import java.io.IOException;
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
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.CartItem;
import model.Customer;
import model.Order;
import util.CheckoutHelper;
import util.DeliveryRules;

@WebServlet("/CheckoutServlet")
public class CheckoutServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final CustomerDAO customerDAO = new CustomerDAO();
    private final OrderDAO orderDAO = new OrderDAO();
    private final CartDAO cartDAO = new CartDAO();

    private boolean isCustomer(HttpSession session) {
        return session != null && "customer".equals(session.getAttribute("userRole"));
    }

    private void clearPayment(HttpSession session) {
        session.removeAttribute("payMethod");
        session.removeAttribute("payRef");
        session.removeAttribute("payAmount");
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
            List<CartItem> items = CheckoutHelper.selectedItems(session);
            if (items.isEmpty()) {
                response.sendRedirect("CartServlet");
                return;
            }

            Customer customer = customerDAO.findById((String) session.getAttribute("userID"));
            if (customer == null) {
                response.sendRedirect("cust_login.jsp");
                return;
            }

            DeliveryRules.Delivery d = (DeliveryRules.Delivery) session.getAttribute("delivery");
            double subtotal = CheckoutHelper.subtotal(items);
            double total = subtotal + (d == null ? 0 : d.fee);

            // Bayaran dah dibuat tapi jumlah berubah? Minta bayar semula.
            Double paidAmount = (Double) session.getAttribute("payAmount");
            if (paidAmount != null && (d == null || Math.abs(paidAmount - total) > 0.005)) {
                clearPayment(session);
            }

            LocalDateTime now = LocalDateTime.now(DeliveryRules.ZONE);

            request.setAttribute("items", items);
            request.setAttribute("subtotal", subtotal);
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
        clearPayment(session);
        response.sendRedirect("CheckoutServlet");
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

            Order order;
            try {
                order = orderDAO.placeOrder((String) session.getAttribute("userID"), items,
                        payMethod, payRef, payAmount, d);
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