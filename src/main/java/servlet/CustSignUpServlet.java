package servlet;

import java.io.IOException;
import java.sql.SQLException;

import dao.CustomerDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import model.Customer;

@WebServlet("/CustSignUpServlet")
public class CustSignUpServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final CustomerDAO customerDAO = new CustomerDAO();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.sendRedirect("cust_signup.jsp");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        String name     = trim(request.getParameter("name"));
        String phone    = trim(request.getParameter("phone"));
        String email    = trim(request.getParameter("email"));
        String password = request.getParameter("password");
        if (password == null) password = "";

        // 1. Validasi
        if (name.isEmpty() || phone.isEmpty() || email.isEmpty() || password.isEmpty()) {
            sendBack(request, response, "Please fill in all fields", name, phone, email);
            return;
        }
        if (name.length() > 100) {
            sendBack(request, response, "Name is too long (maximum 100 characters).", name, phone, email);
            return;
        }
        if (!phone.matches("[0-9+\\-]{7,15}")) {
            sendBack(request, response, "Invalid phone number (7 to 15 digits).", name, phone, email);
            return;
        }
        if (email.length() > 50 || !email.matches("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$")) {
            sendBack(request, response, "Invalid email format .", name, phone, email);
            return;
        }
        if (password.length() < 6) {
            sendBack(request, response, "Password must be at least 6 characters.", name, phone, email);
            return;
        }

        try {
            // 2. Email mesti belum didaftarkan
            if (customerDAO.emailExists(email)) {
                sendBack(request, response, "EThis email is already registered.", name, phone, email);
                return;
            }

            // 3. Daftar (email jadi username)
            Customer c = new Customer();
            c.setCustUsername(email);
            c.setCustPassword(password);
            c.setCustEmail(email);
            c.setCustName(name);
            c.setCustNumHP(phone);
            customerDAO.register(c);

            response.sendRedirect("cust_login.jsp?registered=1");

        } catch (SQLException e) {
            e.printStackTrace();
            // ORA-00001 = unique constraint (dua orang daftar email sama serentak)
            String msg = (e.getErrorCode() == 1)
                    ? "This email is already registered."
                    : "Registration failed: " + e.getMessage();
            sendBack(request, response, msg, name, phone, email);
        }
    }

    private String trim(String s) {
        return (s == null) ? "" : s.trim();
    }

    private void sendBack(HttpServletRequest request, HttpServletResponse response,
                          String error, String name, String phone, String email)
            throws ServletException, IOException {
        request.setAttribute("error", error);
        request.setAttribute("name", name);
        request.setAttribute("phone", phone);
        request.setAttribute("email", email);
        request.getRequestDispatcher("cust_signup.jsp").forward(request, response);
    }
}