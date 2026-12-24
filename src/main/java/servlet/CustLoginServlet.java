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

@WebServlet("/CustLoginServlet")
public class CustLoginServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final CustomerDAO customerDAO = new CustomerDAO();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.sendRedirect("cust_login.jsp");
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
            Customer customer = customerDAO.login(identifier, password);

            if (customer == null) {
                sendBack(request, response, "Incorrect email/username or password.", identifier);
                return;
            }

            // Discard the old session and create a new one
            HttpSession old = request.getSession(false);
            if (old != null) {
                old.invalidate();
            }
            HttpSession session = request.getSession(true);
            session.setAttribute("userID",    customer.getCustID());
            session.setAttribute("userName",  customer.getCustName());
            session.setAttribute("userEmail", customer.getCustEmail());
            session.setAttribute("userRole",  "customer");
            session.setMaxInactiveInterval(30 * 60);   // 30 minutes

            response.sendRedirect("cust_shop.jsp");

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
        request.getRequestDispatcher("cust_login.jsp").forward(request, response);
    }
}