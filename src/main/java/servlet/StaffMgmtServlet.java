package servlet;

import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;
import java.util.List;

import dao.StaffMgmtDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.Staff;

@WebServlet("/StaffMgmtServlet")
public class StaffMgmtServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;
    private static final int PAGE_SIZE = 10;

    private final StaffMgmtDAO dao = new StaffMgmtDAO();

    private String trim(String s) {
        return (s == null) ? "" : s.trim();
    }

    private String cleanQuery(String q) {
        q = trim(q);
        return q.length() > 50 ? q.substring(0, 50) : q;
    }

    private String cleanStatus(String s) {
        return ("active".equals(s) || "inactive".equals(s)) ? s : "all";
    }

    private int parsePage(String s) {
        try {
            return Math.max(1, Integer.parseInt(s));
        } catch (NumberFormatException e) {
            return 1;
        }
    }

    private String backUrl(String status, String q, int page) {
        return "StaffMgmtServlet?status=" + status
             + "&q=" + URLEncoder.encode(q, StandardCharsets.UTF_8) + "&page=" + page;
    }

    // Returns true if the request may continue. Otherwise it has already been redirected.
    private boolean allowed(HttpServletRequest request, HttpServletResponse response) throws IOException {
        HttpSession session = request.getSession(false);
        if (session == null || !"staff".equals(session.getAttribute("userRole"))) {
            response.sendRedirect("staff_login.jsp");
            return false;
        }
        if (!"admin".equals(session.getAttribute("subRole"))) {      // Staff Management is for admins only
            response.sendRedirect("StaffDashboardServlet");
            return false;
        }
        return true;
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        if (!allowed(request, response)) return;

        String status = cleanStatus(request.getParameter("status"));
        String q = cleanQuery(request.getParameter("q"));
        int page = parsePage(request.getParameter("page"));

        try {
            int total = dao.count(status, q);
            int pages = Math.max(1, (int) Math.ceil(total / (double) PAGE_SIZE));
            if (page > pages) page = pages;

            List<Staff> rows = dao.list(status, q, (page - 1) * PAGE_SIZE, PAGE_SIZE);

            request.setAttribute("rows", rows);
            request.setAttribute("choices", dao.supervisorChoices());
            request.setAttribute("status", status);
            request.setAttribute("q", q);
            request.setAttribute("page", page);
            request.setAttribute("pages", pages);
            request.setAttribute("total", total);
            request.setAttribute("pageSize", PAGE_SIZE);

            // Search box in the shared topbar (keeps the current tab)
            request.setAttribute("searchAction", "StaffMgmtServlet");
            request.setAttribute("searchValue", q);
            request.setAttribute("searchExtraName", "status");
            request.setAttribute("searchExtraValue", status);

            request.getRequestDispatcher("staff_management.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            throw new ServletException("Could not load staff: " + e.getMessage(), e);
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        if (!allowed(request, response)) return;

        HttpSession session = request.getSession(false);
        String status = cleanStatus(request.getParameter("status"));
        String q = cleanQuery(request.getParameter("q"));
        int page = parsePage(request.getParameter("page"));
        String act = trim(request.getParameter("act"));

        try {
            switch (act) {
                case "add":    handleAdd(request, session);    break;
                case "update": handleUpdate(request, session); break;
                default: throw new IllegalArgumentException("Unknown action.");
            }
        } catch (IllegalArgumentException e) {
            session.setAttribute("flashErr", e.getMessage());
        } catch (SQLException e) {
            e.printStackTrace();
            // ORA-00001: the same email was added twice at the same time
            session.setAttribute("flashErr", e.getErrorCode() == 1
                    ? "A staff account with this email already exists."
                    : "Database error: " + e.getMessage());
        }

        response.sendRedirect(backUrl(status, q, page));
    }

    private void handleAdd(HttpServletRequest request, HttpSession session) throws SQLException {

        String name  = trim(request.getParameter("name"));
        String email = trim(request.getParameter("email"));
        String phone = trim(request.getParameter("phone")).replaceAll("\\s", "");
        String password = request.getParameter("password");
        if (password == null) password = "";
        String supID = trim(request.getParameter("supID"));

        if (name.isEmpty() || name.length() > 100) {
            throw new IllegalArgumentException("Name is required (maximum 100 characters).");
        }
        if (email.length() > 50 || !email.matches("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$")) {
            throw new IllegalArgumentException("Invalid email format (maximum 50 characters).");
        }
        if (!phone.matches("[0-9+\\-]{7,15}")) {
            throw new IllegalArgumentException("Invalid phone number (7 to 15 digits).");
        }
        if (password.length() < 6 || password.length() > 100) {
            throw new IllegalArgumentException("Password must be between 6 and 100 characters.");
        }
        if (dao.usernameTaken(email)) {
            throw new IllegalArgumentException("A staff account with this email already exists.");
        }
        if (supID.isEmpty()) {
            throw new IllegalArgumentException("Please select a supervisor.");
        }
        if (!dao.isActiveAdmin(supID)) {
            throw new IllegalArgumentException("Please select an admin as the supervisor.");
        }

        String id = dao.add(name, email, phone, password, supID);
        session.setAttribute("flashOk", "Staff account " + id + " created for " + name + ".");
    }

    private void handleUpdate(HttpServletRequest request, HttpSession session) throws SQLException {

        String staffID = trim(request.getParameter("staffID"));
        String supID = trim(request.getParameter("supID"));
        String newStatus = trim(request.getParameter("newStatus"));

        if (staffID.isEmpty()) {
            throw new IllegalArgumentException("Staff member not found.");
        }
        if (!"Active".equals(newStatus) && !"Inactive".equals(newStatus)) {
            throw new IllegalArgumentException("Invalid status.");
        }
        if (supID.isEmpty()) {
            throw new IllegalArgumentException("Please select a supervisor.");
        }

        String error = dao.update(staffID, supID, newStatus);
        if (error != null) {
            throw new IllegalArgumentException(error);
        }
        session.setAttribute("flashOk", "Staff " + staffID + " updated.");
    }
}