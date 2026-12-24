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

@WebServlet("/StaffProfileServlet")
public class StaffProfileServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final StaffDAO staffDAO = new StaffDAO();

    private boolean isStaff(HttpSession session) {
        return session != null && "staff".equals(session.getAttribute("userRole"));
    }

    private String trim(String s) {
        return (s == null) ? "" : s.trim();
    }

    // Loads the supervisor of this staff member (name, email, phone) for the "My Supervisor" card.
    // Admins have no supervisor, so nothing is set for them.
    private void loadSupervisor(Staff staff, HttpServletRequest request) throws SQLException {
        String supID = staff.getSupID();
        if (supID != null && !supID.trim().isEmpty()) {
            request.setAttribute("supervisor", staffDAO.findById(supID));
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (!isStaff(session)) {
            response.sendRedirect("staff_login.jsp");
            return;
        }

        try {
            Staff staff = staffDAO.findById((String) session.getAttribute("userID"));
            if (staff == null) {
                response.sendRedirect("staff_login.jsp");
                return;
            }
            request.setAttribute("staff", staff);
            loadSupervisor(staff, request);
            request.getRequestDispatcher("staff_profile.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            throw new ServletException("Could not load profile: " + e.getMessage(), e);
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession(false);
        if (!isStaff(session)) {
            response.sendRedirect("staff_login.jsp");
            return;
        }

        String staffID  = (String) session.getAttribute("userID");
        String username = trim(request.getParameter("username"));
        String name     = trim(request.getParameter("name"));
        String email    = trim(request.getParameter("email"));
        String phone    = trim(request.getParameter("phone")).replaceAll("\\s", "");
        String address  = trim(request.getParameter("address"));

        String current = request.getParameter("currentPassword");
        String newPw   = request.getParameter("newPassword");
        String confirm = request.getParameter("confirmPassword");
        if (current == null) current = "";
        if (newPw == null) newPw = "";
        if (confirm == null) confirm = "";

        try {
            Staff staff = staffDAO.findById(staffID);
            if (staff == null) {
                response.sendRedirect("staff_login.jsp");
                return;
            }

            // Keep what the user typed, in case something is wrong
            request.setAttribute("staff", staff);
            loadSupervisor(staff, request);
            request.setAttribute("fUsername", username);
            request.setAttribute("fName", name);
            request.setAttribute("fEmail", email);
            request.setAttribute("fPhone", phone);
            request.setAttribute("fAddress", address);

            String error = null;

            if (!username.matches("[A-Za-z0-9._@+\\-]{3,50}")) {
                error = "Username must be 3 to 50 characters (letters, numbers and . _ @ + - only).";
            } else if (name.isEmpty() || name.length() > 100) {
                error = "Full name is required (maximum 100 characters).";
            } else if (email.length() > 100 || !email.matches("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$")) {
                error = "Invalid email format (maximum 100 characters).";
            } else if (!phone.matches("[0-9+\\-]{7,15}")) {
                error = "Invalid phone number (7 to 15 digits).";
            } else if (address.length() > 255) {
                error = "Address is too long (maximum 255 characters).";
            } else if (staffDAO.identifierTaken(username, staffID)) {
                error = "This username is already used by another account.";
            } else if (staffDAO.identifierTaken(email, staffID)) {
                error = "This email is already used by another account.";
            }

            // Password change: only when a new password is typed
            String passwordToSave = null;
            if (error == null && (!newPw.isEmpty() || !confirm.isEmpty())) {
                if (current.isEmpty()) {
                    error = "Enter your current password to change it.";
                } else if (!staffDAO.passwordMatches(staffID, current)) {
                    error = "Your current password is incorrect.";
                } else if (newPw.length() < 6 || newPw.length() > 100) {
                    error = "New password must be between 6 and 100 characters.";
                } else if (!newPw.equals(confirm)) {
                    error = "New password and confirmation do not match.";
                } else if (newPw.equals(current)) {
                    error = "New password must be different from your current password.";
                } else {
                    passwordToSave = newPw;
                }
            }

            if (error != null) {
                request.setAttribute("error", error);
                request.getRequestDispatcher("staff_profile.jsp").forward(request, response);
                return;
            }

            staffDAO.updateProfile(staffID, username, name, email, phone,
                    address.isEmpty() ? null : address, passwordToSave);

            // Keep the name and email shown in the top bar up to date
            session.setAttribute("userName", name);
            session.setAttribute("userEmail", email);

            session.setAttribute("flashOk", passwordToSave != null
                    ? "Profile and password updated."
                    : "Profile updated.");
            response.sendRedirect("StaffProfileServlet");

        } catch (SQLException e) {
            e.printStackTrace();
            // ORA-00001: the username was taken at the same moment
            request.setAttribute("error", e.getErrorCode() == 1
                    ? "This username is already used by another account."
                    : "Could not save: " + e.getMessage());
            try {
                request.getRequestDispatcher("staff_profile.jsp").forward(request, response);
            } catch (Exception ex) {
                throw new ServletException(ex);
            }
        }
    }
}