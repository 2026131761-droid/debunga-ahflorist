package servlet;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import util.DBConnection;                         // <-- tukar ikut class sambungan DB awak

@WebServlet("/ChangePasswordServlet")
public class ChangePasswordServlet extends HttpServlet {

    /**
	 * 
	 */
	private static final long serialVersionUID = 1L;

	/**
     * Kalau password dalam DB awak disimpan sebagai hash (contoh SHA-256 / BCrypt),
     * ubah method ini supaya sama dengan cara register/login awak.
     * Sekarang ia membandingkan teks biasa.
     */
    private String encode(String raw) {
        return raw;
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws IOException {
        response.sendRedirect("ProfileServlet");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (session == null || !"customer".equals(session.getAttribute("userRole"))) {
            response.sendRedirect("cust_login.jsp");
            return;
        }

        // <-- pastikan nama attribute ni sama dengan yang awak set masa login
        Object idObj = session.getAttribute("custId");
        if (idObj == null) {
            response.sendRedirect("cust_login.jsp");
            return;
        }
        String custId = String.valueOf(idObj);

        String current = request.getParameter("currentPassword");
        String newPw   = request.getParameter("newPassword");
        String confirm = request.getParameter("confirmPassword");

        // 1) Semakan asas
        if (current == null || newPw == null || confirm == null
                || current.isEmpty() || newPw.isEmpty() || confirm.isEmpty()) {
            fail(session, response, "Please fill in all password fields.");
            return;
        }
        if (newPw.length() < 6) {
            fail(session, response, "New password must be at least 6 characters.");
            return;
        }
        // 2) New password mesti sama dengan confirm
        if (!newPw.equals(confirm)) {
            fail(session, response, "New password and confirm password do not match.");
            return;
        }
        // 3) Tak boleh sama dengan password lama
        if (newPw.equals(current)) {
            fail(session, response, "New password must be different from current password.");
            return;
        }

        try (Connection con = DBConnection.getConnection()) {

            // 4) Semak current password dengan yang ada dalam database
            String dbPassword = null;
            try (PreparedStatement ps = con.prepareStatement(
                    "SELECT CUST_PASSWORD FROM CUSTOMER WHERE CUST_ID = ?")) {
                ps.setString(1, custId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        dbPassword = rs.getString("CUST_PASSWORD");
                    }
                }
            }

            if (dbPassword == null || !dbPassword.equals(encode(current))) {
                fail(session, response, "Current password is incorrect.");
                return;
            }

            // 5) Semua OK -> kemas kini password
            try (PreparedStatement ps = con.prepareStatement(
                    "UPDATE CUSTOMER SET CUST_PASSWORD = ? WHERE CUST_ID = ?")) {
                ps.setString(1, encode(newPw));
                ps.setString(2, custId);
                ps.executeUpdate();
            }

            session.setAttribute("pwOk", "Password changed successfully.");
            response.sendRedirect("ProfileServlet");

        } catch (Exception e) {
            e.printStackTrace();
            fail(session, response, "Something went wrong. Please try again.");
        }
    }

    private void fail(HttpSession session, HttpServletResponse response, String msg) throws IOException {
        session.setAttribute("pwErr", msg);
        response.sendRedirect("ProfileServlet");
    }
}
