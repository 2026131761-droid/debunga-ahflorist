package servlet;

import java.io.IOException;
import java.sql.SQLException;
import java.util.List;

import dao.ProductDAO;
import dao.ReviewDAO;
import dao.WishlistDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.Product;
import model.Review;

@WebServlet("/ProdViewServlet")
public class ProdViewServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final ProductDAO productDAO   = new ProductDAO();
    private final ReviewDAO  reviewDAO    = new ReviewDAO();
    private final WishlistDAO wishlistDAO = new WishlistDAO();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (session == null || !"customer".equals(session.getAttribute("userRole"))) {
            response.sendRedirect("cust_login.jsp");
            return;
        }

        String prodID = request.getParameter("id");
        if (prodID == null || prodID.trim().isEmpty()) {
            response.sendRedirect("ShopServlet");
            return;
        }

        boolean showAll = "1".equals(request.getParameter("all"));
        String custID = (String) session.getAttribute("userID");

        // Optional: the order the customer wants to review (from the Rate button in My Purchase)
        String preferredOrder = request.getParameter("order");
        if (preferredOrder != null && preferredOrder.trim().isEmpty()) preferredOrder = null;

        try {
            Product product = productDAO.findById(prodID.trim());
            if (product == null) {
                response.sendRedirect("ShopServlet");
                return;
            }

            List<Review> reviews = reviewDAO.findByProduct(product.getProdID(), showAll ? 1000 : 5);
            double[] summary = reviewDAO.summary(product.getProdID());
            boolean wished = wishlistDAO.isWished(custID, product.getProdID());

            // The review form only appears for a delivered order that has not been reviewed yet
            String reviewOrderID = reviewDAO.findReviewableOrder(custID, product.getProdID(), preferredOrder);
            if (reviewOrderID == null && preferredOrder != null) {
                reviewOrderID = reviewDAO.findReviewableOrder(custID, product.getProdID(), null);
            }

            request.setAttribute("product", product);
            request.setAttribute("reviews", reviews);
            request.setAttribute("avgRating", summary[0]);
            request.setAttribute("reviewCount", (int) summary[1]);
            request.setAttribute("wished", wished);
            request.setAttribute("showAll", showAll);
            request.setAttribute("reviewOrderID", reviewOrderID);
            request.getRequestDispatcher("cust_prodView.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            throw new ServletException("Could not load product details: " + e.getMessage(), e);
        }
    }
}