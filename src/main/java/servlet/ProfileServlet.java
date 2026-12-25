package servlet;

import java.io.IOException;
import java.sql.SQLException;

import dao.CustomerDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.Customer;

@WebServlet("/ProfileServlet")
public class ProfileServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final CustomerDAO customerDAO = new CustomerDAO();

    private boolean isCustomer(HttpSession session) {
        return session != null && "customer".equals(session.getAttribute("userRole"));
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (!isCustomer(session)) {
            response.sendRedirect("cust_login.jsp");
            return;
        }

        try {
            Customer c = customerDAO.findById((String) session.getAttribute("userID"));
            if (c == null) {
                response.sendRedirect("cust_login.jsp");
                return;
            }
            request.setAttribute("customer", c);
            request.getRequestDispatcher("cust_profile.jsp").forward(request, response);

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
        if (!isCustomer(session)) {
            response.sendRedirect("cust_login.jsp");
            return;
        }

        String custID   = (String) session.getAttribute("userID");
        String name     = trim(request.getParameter("name"));
        String username = trim(request.getParameter("username"));
        String phone    = trim(request.getParameter("phone")).replaceAll("\\s", "");
        String email    = trim(request.getParameter("email"));
        String address  = trim(request.getParameter("address"));

        try {
            Customer c = customerDAO.findById(custID);
            if (c == null) {
                response.sendRedirect("cust_login.jsp");
                return;
            }

            // Nilai yang user taip (dipaparkan balik kalau ada ralat)
            request.setAttribute("customer", c);
            request.setAttribute("fName", name);
            request.setAttribute("fUsername", username);
            request.setAttribute("fPhone", phone);
            request.setAttribute("fEmail", email);
            request.setAttribute("fAddress", address);

            String error = null;
            if (name.isEmpty() || name.length() > 100) {
                error = "Name is required (maximum 100 characters).";
            } else if (username.isEmpty() || username.length() > 50 || username.contains(" ")) {
                error = "Username is required, maximum 50 characters, and cannot contain spaces.";
            } else if (!phone.matches("[0-9+\\-]{7,15}")) {
                error = "Invalid phone number (7 to 15 digits).";
            } else if (email.length() > 50 || !email.matches("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$")) {
                error = "Invalid email format (maximum 50 characters).";
            } else if (address.length() > 255) {
                error = "Address is too long (maximum 255 characters).";
            } else if (customerDAO.usernameUsedByOther(username, custID)) {
                error = "This username is already taken by another account.";
            } else if (customerDAO.emailUsedByOther(email, custID)) {
                error = "This email is already used by another account.";
            }

            if (error != null) {
                request.setAttribute("error", error);
                request.getRequestDispatcher("cust_profile.jsp").forward(request, response);
                return;
            }

            c.setCustName(name);
            c.setCustUsername(username);
            c.setCustNumHP(phone);
            c.setCustEmail(email);
            c.setCustAddress(address.isEmpty() ? null : address);
            customerDAO.updateProfile(c);

            // Kemas kini nama, username dan email dalam session
            session.setAttribute("userName", name);
            session.setAttribute("userEmail", email);
            session.setAttribute("userUsername", username);

            response.sendRedirect("ProfileServlet?saved=1");

        } catch (SQLException e) {
            e.printStackTrace();
            String msg = "23505".equals(e.getSQLState())
                    ? "This username or email is already used by another account."
                    : "Could not save: " + e.getMessage();
            request.setAttribute("error", msg);
            try {
                request.getRequestDispatcher("cust_profile.jsp").forward(request, response);
            } catch (Exception ex) {
                throw new ServletException(ex);
            }
        }
    }

    private String trim(String s) {
        return (s == null) ? "" : s.trim();
    }
}