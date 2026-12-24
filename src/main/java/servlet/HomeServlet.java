package servlet;

import java.io.IOException;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

import dao.ProductDAO;
import dao.ReviewDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import model.Product;
import model.Review;

@WebServlet("/HomeServlet")
public class HomeServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;
    private static final int FEATURED_COUNT = 6;
    private static final int REVIEW_COUNT = 6;
    private static final int MAX_REVIEW_LENGTH = 240;

    private final ProductDAO productDAO = new ProductDAO();
    private final ReviewDAO reviewDAO = new ReviewDAO();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        List<Product> featured = new ArrayList<>();
        List<Review> reviews = new ArrayList<>();

        // The homepage is public, so a database problem must not break the whole page
        try {
            featured = productDAO.findFeatured(FEATURED_COUNT);
        } catch (SQLException e) {
            e.printStackTrace();
        }

        try {
            reviews = reviewDAO.findForHome(REVIEW_COUNT);
            for (Review r : reviews) {
                r.setCustName(titleCase(r.getCustName()));
                r.setRevText(shorten(r.getRevText()));
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        request.setAttribute("featured", featured);
        request.setAttribute("reviews", reviews);
        request.setAttribute("homeLoaded", Boolean.TRUE);   // homepage.jsp sends visitors here if this is missing

        request.getRequestDispatcher("homepage.jsp").forward(request, response);
    }

    // "LIM MIN YEN" -> "Lim Min Yen", "KUMAR A/L RAJAN" -> "Kumar A/L Rajan"
    private String titleCase(String s) {
        if (s == null) return "";
        StringBuilder sb = new StringBuilder();
        boolean up = true;
        for (char ch : s.trim().toLowerCase().toCharArray()) {
            sb.append(up ? Character.toUpperCase(ch) : ch);
            up = (ch == ' ' || ch == '-' || ch == '\'' || ch == '/');
        }
        return sb.toString();
    }

    private String shorten(String s) {
        if (s == null) return "";
        s = s.trim();
        return s.length() > MAX_REVIEW_LENGTH ? s.substring(0, MAX_REVIEW_LENGTH - 3).trim() + "..." : s;
    }
}