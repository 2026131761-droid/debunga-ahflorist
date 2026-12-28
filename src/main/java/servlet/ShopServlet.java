package servlet;

import java.io.IOException;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;

import dao.ProductDAO;
import dao.WishlistDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.Product;

@WebServlet("/ShopServlet")
public class ShopServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final ProductDAO productDAO = new ProductDAO();
    private final WishlistDAO wishlistDAO = new WishlistDAO();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        // Hanya customer yang dah login
        HttpSession session = request.getSession(false);
        if (session == null || !"customer".equals(session.getAttribute("userRole"))) {
            response.sendRedirect("cust_login.jsp");
            return;
        }

        // Tapis ikut jenis: all / fresh / artificial
        String type = request.getParameter("type");
        if (!"fresh".equals(type) && !"artificial".equals(type)) {
            type = "all";
        }

        try {
            List<Product> products = productDAO.findByType(type);

            // Senarai prodID yang ada dalam wishlist customer (untuk love merah)
            String custID = (String) session.getAttribute("userID");
            List<String> wishedIDs = new ArrayList<>();
            for (Product w : wishlistDAO.findProducts(custID)) {
                wishedIDs.add(w.getProdID());
            }

            // Senarai ID untuk label BEST SELLER & NEW (top 3 setiap satu)
            Set<String> bestSellerIDs = productDAO.findBestSellerIDs(3);
            Set<String> newProductIDs = productDAO.findNewProductIDs(3);

            request.setAttribute("products", products);
            request.setAttribute("type", type);
            request.setAttribute("wishedIDs", wishedIDs);
            request.setAttribute("bestSellerIDs", bestSellerIDs);
            request.setAttribute("newProductIDs", newProductIDs);
            request.getRequestDispatcher("cust_shop.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            throw new ServletException("Could not load products:  " + e.getMessage(), e);
        }
    }
}