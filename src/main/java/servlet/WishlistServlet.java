package servlet;

import java.io.IOException;
import java.sql.SQLException;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import dao.ReviewDAO;
import dao.WishlistDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.Product;

@WebServlet("/WishlistServlet")
public class WishlistServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final WishlistDAO wishlistDAO = new WishlistDAO();
    private final ReviewDAO reviewDAO = new ReviewDAO();

    private boolean isCustomer(HttpSession session) {
        return session != null && "customer".equals(session.getAttribute("userRole"));
    }

    // Papar senarai wishlist
    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (!isCustomer(session)) {
            response.sendRedirect("cust_login.jsp");
            return;
        }

        String custID = (String) session.getAttribute("userID");

        try {
            List<Product> products = wishlistDAO.findProducts(custID);

            // Purata bintang dan bilangan review untuk setiap produk
            Map<String, double[]> summaries = new HashMap<>();
            for (Product p : products) {
                summaries.put(p.getProdID(), reviewDAO.summary(p.getProdID()));
            }

            request.setAttribute("products", products);
            request.setAttribute("summaries", summaries);
            request.getRequestDispatcher("cust_wishlist.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            throw new ServletException("Could not load wishlist: " + e.getMessage(), e);
        }
    }

    // Tambah / buang. Datang dari halaman shop, produk atau wishlist.
    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        // TAMBAH: request AJAX dari halaman shop (tiada redirect, balas teks "OK" je)
        boolean ajax = "1".equals(request.getParameter("ajax"));

        HttpSession session = request.getSession(false);
        if (!isCustomer(session)) {
            if (ajax) {
                response.sendError(HttpServletResponse.SC_UNAUTHORIZED);
            } else {
                response.sendRedirect("cust_login.jsp");
            }
            return;
        }

        String prodID = request.getParameter("prodID");
        if (prodID == null || prodID.trim().isEmpty()) {
            if (ajax) {
                response.sendError(HttpServletResponse.SC_BAD_REQUEST);
            } else {
                response.sendRedirect("WishlistServlet");
            }
            return;
        }
        prodID = prodID.trim();

        try {
            wishlistDAO.toggle((String) session.getAttribute("userID"), prodID);

            // TAMBAH: AJAX berhenti kat sini, halaman kekal tak berubah
            if (ajax) {
                response.setContentType("text/plain;charset=UTF-8");
                response.getWriter().write("OK");
                return;
            }

            String from = request.getParameter("from");

            if ("wishlist".equals(from)) {
                response.sendRedirect("WishlistServlet");

            } else if ("shop".equals(from)) {
                // Balik ke shop, kekalkan penapis (all / fresh / artificial)
                String type = request.getParameter("type");
                if (!"fresh".equals(type) && !"artificial".equals(type)) {
                    type = "all";
                }
                response.sendRedirect("ShopServlet?type=" + type);

            } else {
                response.sendRedirect("ProdViewServlet?id=" + prodID);
            }

        } catch (SQLException e) {
            e.printStackTrace();
            if (ajax) {
                response.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
                return;
            }
            throw new ServletException("Could not update wishlist: " + e.getMessage(), e);
        }
    }
}