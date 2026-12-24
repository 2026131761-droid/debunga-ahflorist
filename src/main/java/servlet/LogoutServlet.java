package servlet;

import java.io.IOException;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

@WebServlet("/LogoutServlet")
public class LogoutServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        String target = "cust_login.jsp?loggedout=1";

        HttpSession session = request.getSession(false);
        if (session != null) {
            // Ambil role dulu sebelum session dibuang
            if ("staff".equals(session.getAttribute("userRole"))) {
                target = "staff_login.jsp?loggedout=1";
            }
            session.invalidate();
        }
        response.sendRedirect(target);
    }
}