package servlet;

import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.UUID;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.CartItem;
import util.CheckoutHelper;
import util.DeliveryRules;

@WebServlet("/PaymentServlet")
public class PaymentServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.sendRedirect("CheckoutServlet");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        response.setContentType("text/plain; charset=UTF-8");

        HttpSession session = request.getSession(false);
        if (session == null || !"customer".equals(session.getAttribute("userRole"))) {
            response.getWriter().write("ERR:Your session has expired. Please log in again.");
            return;
        }

        String method = request.getParameter("method");   // "qr" or "card"

        try {
            List<CartItem> items = CheckoutHelper.selectedItems(session);
            if (items.isEmpty()) {
                response.getWriter().write("ERR: There are no items to pay for.");
                return;
            }

            DeliveryRules.Delivery d = (DeliveryRules.Delivery) session.getAttribute("delivery");
            if (d == null) {
                response.getWriter().write("ERR: Please confirm your delivery details first.");
                return;
            }
            String slotError = DeliveryRules.check(d);      // slot mungkin dah lepas
            if (slotError != null) {
                response.getWriter().write("ERR: " + slotError);
                return;
            }

            // Kira jumlah termasuk diskaun voucher jika ada dalam session
            double subtotal = CheckoutHelper.subtotal(items);
            Double discountObj = (Double) session.getAttribute("discountAmount");
            double discount = (discountObj != null && discountObj > 0) ? discountObj : 0.0;
            if (discount > subtotal) discount = subtotal;

            double total = Math.round((subtotal - discount + d.fee) * 100) / 100.0;
            if (total < 0) total = 0.0;

            String dbMethod;
            String reference;

            if ("qr".equals(method)) {
                dbMethod = "QR code";      // must match the CHECK constraint payMethod_CK
                String ref = request.getParameter("reference");
                ref = (ref == null) ? "" : ref.trim().toUpperCase();
                if (!ref.matches("[A-Z0-9_-]{6,30}")) {
                    response.getWriter().write("ERR: The payment reference must be 6 to 30 letters or numbers.");
                    return;
                }
                reference = ref;

            } else if ("card".equals(method)) {
                String error = validateCard(
                        request.getParameter("cardNumber"),
                        request.getParameter("cardName"),
                        request.getParameter("expiry"),
                        request.getParameter("cvv"));
                if (error != null) {
                    response.getWriter().write("ERR: " + error);
                    return;
                }
                dbMethod = "card";
                // The card number is NOT stored anywhere. Only a transaction reference is kept.
                reference = "CARD-"
                        + LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMddHHmmss"))
                        + "-" + UUID.randomUUID().toString().substring(0, 6).toUpperCase();

            } else {
                response.getWriter().write("ERR: Please choose a payment method.");
                return;
            }

            session.setAttribute("payMethod", dbMethod);
            session.setAttribute("payRef", reference);
            session.setAttribute("payAmount", total);
            response.getWriter().write("OK");

        } catch (SQLException e) {
            e.printStackTrace();
            response.getWriter().write("ERR: System error. Please try again.");
        }
    }

    private String validateCard(String number, String name, String expiry, String cvv) {

        String digits = (number == null) ? "" : number.replaceAll("[\\s-]", "");
        if (!digits.matches("\\d{13,19}") || !luhn(digits)) {
            return "Invalid card number.";
        }
        if (name == null || name.trim().isEmpty() || name.trim().length() > 60) {
            return "Please enter the name on the card.";
        }
        if (expiry == null || !expiry.trim().matches("(0[1-9]|1[0-2])/\\d{2}")) {
            return "Expiry date must be in MM/YY format.";
        }
        String[] parts = expiry.trim().split("/");
        YearMonth exp = YearMonth.of(2000 + Integer.parseInt(parts[1]), Integer.parseInt(parts[0]));
        if (exp.isBefore(YearMonth.now())) {
            return "This card has expired.";
        }
        if (cvv == null || !cvv.trim().matches("\\d{3,4}")) {
            return "CVV must be 3 or 4 digits.";
        }
        return null;
    }

    private boolean luhn(String num) {
        int sum = 0;
        boolean alt = false;
        for (int i = num.length() - 1; i >= 0; i--) {
            int n = num.charAt(i) - '0';
            if (alt) {
                n *= 2;
                if (n > 9) n -= 9;
            }
            sum += n;
            alt = !alt;
        }
        return sum % 10 == 0;
    }
}