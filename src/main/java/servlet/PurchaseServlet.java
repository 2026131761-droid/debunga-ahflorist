package servlet;

import java.io.IOException;
import java.sql.SQLException;
import java.util.List;

import dao.PurchaseDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.Order;

@WebServlet("/PurchaseServlet")
public class PurchaseServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final PurchaseDAO purchaseDAO = new PurchaseDAO();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (session == null || !"customer".equals(session.getAttribute("userRole"))) {
            response.sendRedirect("cust_login.jsp");
            return;
        }

        // Tab: all / preparing / receive / completed  ->  status dalam database
        String tab = request.getParameter("tab");
        String status;
        if ("preparing".equals(tab)) {
            status = "Pending";
        } else if ("receive".equals(tab)) {
            status = "Completed";
        } else if ("completed".equals(tab)) {
            status = "Delivered";
        } else {
            tab = "all";
            status = null;
        }

        try {
            List<Order> orders = purchaseDAO.findByCustomer((String) session.getAttribute("userID"), status);
            request.setAttribute("orders", orders);
            request.setAttribute("tab", tab);
            request.getRequestDispatcher("cust_tracking.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            throw new ServletException("Could not load purchases:  " + e.getMessage(), e);
        }
    }
}