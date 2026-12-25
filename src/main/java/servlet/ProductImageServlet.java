package servlet;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Arrays;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import util.DBConnection;
import util.ImageUploader;

@WebServlet("/images/products/*")
public class ProductImageServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        String id = request.getPathInfo();
        if (id == null || id.length() < 2) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }
        id = id.substring(1);

        if (!id.matches("[A-Za-z0-9]{1,10}")) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement("SELECT prod_image FROM product WHERE prod_id = ?")) {

            ps.setString(1, id);

            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    response.sendError(HttpServletResponse.SC_NOT_FOUND);
                    return;
                }

                byte[] img = rs.getBytes(1);
                if (img == null || img.length == 0) {
                    response.sendError(HttpServletResponse.SC_NOT_FOUND);
                    return;
                }

                byte[] head = Arrays.copyOf(img, Math.min(12, img.length));
                String mime = ImageUploader.mimeType(head);

                response.setContentType(mime != null ? mime : "image/jpeg");
                response.setContentLength(img.length);
                response.setHeader("Cache-Control", "no-cache");
                response.setHeader("X-Content-Type-Options", "nosniff");

                response.getOutputStream().write(img);
            }

        } catch (SQLException e) {
            e.printStackTrace();
            response.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
        }
    }
}