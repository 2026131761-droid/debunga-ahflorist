package servlet;

import java.io.IOException;
import java.sql.SQLException;

import dao.AnalyticsDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.SalesStats;

@WebServlet("/StaffDashboardServlet")
public class StaffDashboardServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final AnalyticsDAO analyticsDAO = new AnalyticsDAO();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        // Staff dan admin sama-sama userRole "staff"
        HttpSession session = request.getSession(false);
        if (session == null || !"staff".equals(session.getAttribute("userRole"))) {
            response.sendRedirect("staff_login.jsp");
            return;
        }

        try {
            SalesStats stats = analyticsDAO.load();
            request.setAttribute("stats", stats);
            request.getRequestDispatcher("staff_dashboard.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            throw new ServletException("Could not load analytics: " + e.getMessage(), e);
        }
    }
}