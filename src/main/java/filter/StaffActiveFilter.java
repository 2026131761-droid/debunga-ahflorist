package filter;

import java.io.IOException;
import java.sql.SQLException;

import dao.StaffDAO;
import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

// Every staff page checks that the logged-in staff account is still Active.
// When a new staff page (servlet) is added, add its URL to urlPatterns.
@WebFilter(urlPatterns = {
        "/StaffDashboardServlet", "/OrderMgmtServlet", "/ProductMgmtServlet", "/StaffMgmtServlet", "/StaffProfileServlet" })
public class StaffActiveFilter implements Filter {

    private final StaffDAO staffDAO = new StaffDAO();

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {

        HttpServletRequest req = (HttpServletRequest) request;
        HttpServletResponse resp = (HttpServletResponse) response;

        HttpSession session = req.getSession(false);
        if (session != null && "staff".equals(session.getAttribute("userRole"))) {
            try {
                if (!staffDAO.isActive((String) session.getAttribute("userID"))) {
                    session.invalidate();
                    resp.sendRedirect(req.getContextPath() + "/staff_login.jsp?inactive=1");
                    return;
                }
            } catch (SQLException e) {
                throw new ServletException("Could not check the staff account: " + e.getMessage(), e);
            }
        }
        chain.doFilter(request, response);
    }
}