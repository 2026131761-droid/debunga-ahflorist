package servlet;

import java.io.IOException;
import java.io.InputStream;
import java.sql.Blob;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import util.DBConnection;
import util.ImageUploader;

// Serves images/products/<Prod_ID> straight from the Prod_Image BLOB column.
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

        // Product IDs look like PRD0001
        if (!id.matches("[A-Za-z0-9]{1,10}")) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement("SELECT Prod_Image FROM product WHERE Prod_ID = ?")) {

            ps.setString(1, id);

            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    response.sendError(HttpServletResponse.SC_NOT_FOUND);
                    return;
                }

                Blob blob = rs.getBlob(1);
                if (blob == null || blob.length() == 0) {
                    response.sendError(HttpServletResponse.SC_NOT_FOUND);
                    return;
                }

                byte[] head = blob.getBytes(1, (int) Math.min(12, blob.length()));
                String mime = ImageUploader.mimeType(head);

                response.setContentType(mime != null ? mime : "application/octet-stream");
                response.setContentLengthLong(blob.length());
                response.setHeader("Cache-Control", "no-cache");          // always show the latest image
                response.setHeader("X-Content-Type-Options", "nosniff");

                try (InputStream in = blob.getBinaryStream()) {
                    in.transferTo(response.getOutputStream());
                }
            }

        } catch (SQLException e) {
            e.printStackTrace();
            response.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
        }
    }
}