package servlet;

import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;
import java.util.List;

import dao.StaffOrderDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.OrderRow;

@WebServlet("/OrderMgmtServlet")
public class OrderMgmtServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;
    private static final int PAGE_SIZE = 10;

    private final StaffOrderDAO orderDAO = new StaffOrderDAO();

    private boolean isStaff(HttpSession session) {
        return session != null && "staff".equals(session.getAttribute("userRole"));
    }

    private String cleanQuery(String q) {
        if (q == null) return "";
        q = q.trim();
        if (q.startsWith("#")) q = q.substring(1).trim();
        return q.length() > 50 ? q.substring(0, 50) : q;
    }

    private int parsePage(String s) {
        try {
            return Math.max(1, Integer.parseInt(s));
        } catch (NumberFormatException e) {
            return 1;
        }
    }

    private String backUrl(String q, int page) {
        return "OrderMgmtServlet?q=" + URLEncoder.encode(q, StandardCharsets.UTF_8) + "&page=" + page;
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (!isStaff(session)) {
            response.sendRedirect("staff_login.jsp");
            return;
        }

        String q = cleanQuery(request.getParameter("q"));
        int page = parsePage(request.getParameter("page"));

        try {
            int total = orderDAO.count(q);
            int pages = Math.max(1, (int) Math.ceil(total / (double) PAGE_SIZE));
            if (page > pages) page = pages;

            List<OrderRow> rows = orderDAO.list(q, (page - 1) * PAGE_SIZE, PAGE_SIZE);

            request.setAttribute("counters", orderDAO.counters());
            request.setAttribute("rows", rows);
            request.setAttribute("q", q);
            request.setAttribute("page", page);
            request.setAttribute("pages", pages);
            request.setAttribute("total", total);
            request.setAttribute("pageSize", PAGE_SIZE);

            // Used by the search box in the shared topbar
            request.setAttribute("searchAction", "OrderMgmtServlet");
            request.setAttribute("searchValue", q);

            request.getRequestDispatcher("staff_orders.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            throw new ServletException("Could not load orders: " + e.getMessage(), e);
        }
    }

    // Change an order's status
    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession(false);
        if (!isStaff(session)) {
            response.sendRedirect("staff_login.jsp");
            return;
        }

        String q = cleanQuery(request.getParameter("q"));
        int page = parsePage(request.getParameter("page"));

        String orderID = request.getParameter("orderID");
        String status  = request.getParameter("status");

        if (orderID == null || orderID.trim().isEmpty()
                || !("Completed".equals(status) || "Delivered".equals(status))) {
            session.setAttribute("flashErr", "Invalid status change.");
            response.sendRedirect(backUrl(q, page));
            return;
        }
        orderID = orderID.trim();

        try {
            String error = orderDAO.updateStatus(orderID, status, (String) session.getAttribute("userID"));

            if (error != null) {
                session.setAttribute("flashErr", error);
            } else {
                String label = "Completed".equals(status) ? "out for delivery" : "delivered";
                session.setAttribute("flashOk", "Order " + orderID + " is now " + label + ".");
            }
            response.sendRedirect(backUrl(q, page));

        } catch (SQLException e) {
            e.printStackTrace();
            session.setAttribute("flashErr", "Could not update the order. Please try again.");
            response.sendRedirect(backUrl(q, page));
        }
    }
}