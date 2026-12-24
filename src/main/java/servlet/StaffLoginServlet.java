package servlet;

import java.io.IOException;
import java.sql.SQLException;

import dao.StaffDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.Staff;

@WebServlet("/StaffLoginServlet")
public class StaffLoginServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final StaffDAO staffDAO = new StaffDAO();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.sendRedirect("staff_login.jsp");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        // The field is still named "email" in the form, but it accepts an email OR a username
        String identifier = request.getParameter("email");
        String password   = request.getParameter("password");
        identifier = (identifier == null) ? "" : identifier.trim();

        if (identifier.isEmpty() || password == null || password.isEmpty()) {
            sendBack(request, response, "Please enter your email or username and password.", identifier);
            return;
        }

        try {
            Staff staff = staffDAO.login(identifier, password);

            if (staff == null) {
                sendBack(request, response, "Incorrect email/username or password.", identifier);
                return;
            }
            // An inactive account cannot log in
            if ("Inactive".equals(staff.getStaffStatus())) {
                sendBack(request, response, "This account has been deactivated. Please contact an admin.", identifier);
                return;
            }

            HttpSession old = request.getSession(false);
            if (old != null) {
                old.invalidate();
            }
            HttpSession session = request.getSession(true);
            session.setAttribute("userID",    staff.getStaffID());
            session.setAttribute("userName",  staff.getStaffName());
            session.setAttribute("userEmail", staff.getStaffEmail());
            session.setAttribute("userRole",  "staff");              // staff and admin are both "staff"
            session.setAttribute("subRole",   staff.getStaffRole()); // "admin" or "staff"
            session.setMaxInactiveInterval(30 * 60);                 // 30 minutes

            response.sendRedirect("StaffDashboardServlet");

        } catch (SQLException e) {
            e.printStackTrace();
            sendBack(request, response, "Login failed: " + e.getMessage(), identifier);
        }
    }

    private void sendBack(HttpServletRequest request, HttpServletResponse response,
                          String error, String identifier)
            throws ServletException, IOException {
        request.setAttribute("error", error);
        request.setAttribute("email", identifier);
        request.getRequestDispatcher("staff_login.jsp").forward(request, response);
    }
}