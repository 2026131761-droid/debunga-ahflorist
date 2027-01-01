package servlet;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.Date;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;

import dao.VoucherDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.Voucher;

@WebServlet("/VoucherMgmtServlet")
public class VoucherMgmtServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final VoucherDAO voucherDAO = new VoucherDAO();

    // HANYA admin sahaja yang dibenarkan
    private boolean isAdmin(HttpSession session) {
        if (session == null) return false;
        String userRole = (String) session.getAttribute("userRole");
        String subRole  = (String) session.getAttribute("subRole");
        return "staff".equalsIgnoreCase(userRole) && "admin".equalsIgnoreCase(subRole);
    }

    private void redirectUnauthorized(HttpServletRequest request, HttpServletResponse response, HttpSession session)
            throws IOException {
        if (session == null || session.getAttribute("userRole") == null) {
            response.sendRedirect("staff_login.jsp");
        } else {
            response.sendRedirect("staff_dashboard.jsp");
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (!isAdmin(session)) {
            redirectUnauthorized(request, response, session);
            return;
        }

        try {
            // Jika admin klik butang Edit pada salah satu baris
            String editIdStr = request.getParameter("editId");
            if (editIdStr != null && !editIdStr.trim().isEmpty()) {
                int editId = Integer.parseInt(editIdStr.trim());
                Voucher editVoucher = voucherDAO.findById(editId);
                request.setAttribute("editVoucher", editVoucher);
            }

            List<Voucher> vouchers = voucherDAO.findAll();

            // Kira jumlah untuk 3 kad ringkasan di bahagian atas
            int activeCount = 0;
            int inactiveCount = 0;
            int expiredCount = 0;
            LocalDate today = LocalDate.now();

            for (Voucher v : vouchers) {
                boolean isExpired = (v.getExpiryDate() != null
                        && v.getExpiryDate().toLocalDate().isBefore(today));

                if (isExpired) {
                    expiredCount++;
                } else if (v.isActive()) {
                    activeCount++;
                } else {
                    inactiveCount++;
                }
            }

            request.setAttribute("vouchers", vouchers);
            request.setAttribute("activeCount", activeCount);
            request.setAttribute("inactiveCount", inactiveCount);
            request.setAttribute("expiredCount", expiredCount);

            // Ambil mesej flash dari session (jika ada)
            String okMsg = (String) session.getAttribute("vOk");
            String errMsg = (String) session.getAttribute("vErr");
            session.removeAttribute("vOk");
            session.removeAttribute("vErr");
            request.setAttribute("vOk", okMsg);
            request.setAttribute("vErr", errMsg);

            request.getRequestDispatcher("staff_vouchers.jsp").forward(request, response);

        } catch (SQLException | NumberFormatException e) {
            e.printStackTrace();
            throw new ServletException("Could not load vouchers: " + e.getMessage(), e);
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession(false);
        if (!isAdmin(session)) {
            redirectUnauthorized(request, response, session);
            return;
        }

        String action = trim(request.getParameter("action"));

        try {
            if ("delete".equalsIgnoreCase(action)) {
                int id = Integer.parseInt(trim(request.getParameter("voucherId")));
                voucherDAO.delete(id);
                session.setAttribute("vOk", "Voucher deleted successfully.");
                response.sendRedirect("VoucherMgmtServlet");
                return;
            }

            // Untuk tindakan add atau update
            String code = trim(request.getParameter("code")).toUpperCase();
            String discountType = trim(request.getParameter("discountType")).toUpperCase();
            String valueStr = trim(request.getParameter("discountValue"));
            String minSpendStr = trim(request.getParameter("minSpend"));
            String expiryStr = trim(request.getParameter("expiryDate"));
            boolean active = request.getParameter("active") != null;

            if (code.isEmpty() || code.length() > 30 || code.contains(" ")) {
                session.setAttribute("vErr", "Voucher code is required (max 30 chars, no spaces).");
                response.sendRedirect("VoucherMgmtServlet");
                return;
            }

            if (!"FIXED".equals(discountType) && !"PERCENT".equals(discountType)) {
                discountType = "FIXED";
            }

            BigDecimal discountValue = new BigDecimal(valueStr);
            if (discountValue.compareTo(BigDecimal.ZERO) <= 0) {
                session.setAttribute("vErr", "Discount value must be greater than 0.");
                response.sendRedirect("VoucherMgmtServlet");
                return;
            }
            if ("PERCENT".equals(discountType) && discountValue.compareTo(new BigDecimal("100")) > 0) {
                session.setAttribute("vErr", "Percentage discount cannot exceed 100%.");
                response.sendRedirect("VoucherMgmtServlet");
                return;
            }

            BigDecimal minSpend = minSpendStr.isEmpty() ? BigDecimal.ZERO : new BigDecimal(minSpendStr);
            Date expiryDate = expiryStr.isEmpty() ? null : Date.valueOf(expiryStr);

            Voucher v = new Voucher();
            v.setCode(code);
            v.setDiscountType(discountType);
            v.setDiscountValue(discountValue);
            v.setMinSpend(minSpend);
            v.setExpiryDate(expiryDate);
            v.setActive(active);

            if ("update".equalsIgnoreCase(action)) {
                int id = Integer.parseInt(trim(request.getParameter("voucherId")));
                v.setVoucherId(id);
                voucherDAO.update(v);
                session.setAttribute("vOk", "Voucher " + code + " updated successfully.");
            } else {
                voucherDAO.insert(v);
                session.setAttribute("vOk", "Voucher " + code + " added successfully.");
            }

        } catch (SQLException e) {
            e.printStackTrace();
            if ("23505".equals(e.getSQLState())) {
                session.setAttribute("vErr", "This voucher code already exists.");
            } else {
                session.setAttribute("vErr", "Database error: " + e.getMessage());
            }
        } catch (IllegalArgumentException e) {
            session.setAttribute("vErr", "Invalid number or date format.");
        }

        response.sendRedirect("VoucherMgmtServlet");
    }

    private String trim(String s) {
        return (s == null) ? "" : s.trim();
    }
}