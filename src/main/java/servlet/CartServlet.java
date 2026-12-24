package servlet;

import java.io.IOException;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;
import java.util.Map;

import dao.CartDAO;
import dao.ProductDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.CartItem;
import model.Product;

@WebServlet("/CartServlet")
public class CartServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final ProductDAO productDAO = new ProductDAO();
    private final CartDAO cartDAO = new CartDAO();

    // Bakul diambil dari database, salinan disimpan dalam session untuk checkout
    private Map<String, Integer> getCart(HttpSession session) throws SQLException {
        Map<String, Integer> cart = cartDAO.load((String) session.getAttribute("userID"));
        session.setAttribute("cart", cart);
        return cart;
    }

    private void saveCart(HttpSession session, Map<String, Integer> cart) throws SQLException {
        cartDAO.save((String) session.getAttribute("userID"), cart);
    }

    private boolean isCustomer(HttpSession session) {
        return session != null && "customer".equals(session.getAttribute("userRole"));
    }

    // Papar cart
    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (!isCustomer(session)) {
            response.sendRedirect("cust_login.jsp");
            return;
        }

        List<CartItem> items = new ArrayList<>();

        try {
            Map<String, Integer> cart = getCart(session);
            boolean changed = false;

            Iterator<Map.Entry<String, Integer>> it = cart.entrySet().iterator();
            while (it.hasNext()) {
                Map.Entry<String, Integer> e = it.next();
                Product p = productDAO.findById(e.getKey());

                // Produk dah dibuang atau kehabisan stok: keluarkan dari bakul
                if (p == null || p.getProdStock() <= 0) {
                    it.remove();
                    changed = true;
                    continue;
                }
                // Kuantiti tak boleh lebih dari stok semasa
                int qty = Math.min(e.getValue(), p.getProdStock());
                if (qty != e.getValue()) {
                    e.setValue(qty);
                    changed = true;
                }
                items.add(new CartItem(p, qty));
            }
            if (changed) saveCart(session, cart);

        } catch (SQLException ex) {
            ex.printStackTrace();
            throw new ServletException("Could not load cart: " + ex.getMessage(), ex);
        }

        request.setAttribute("items", items);
        request.getRequestDispatcher("cust_cart.jsp").forward(request, response);
    }

    // add / buy / inc / dec / remove
    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (!isCustomer(session)) {
            response.sendRedirect("cust_login.jsp");
            return;
        }

        String prodID = request.getParameter("prodID");
        String action = request.getParameter("action");
        if (prodID == null || prodID.trim().isEmpty() || action == null) {
            response.sendRedirect("CartServlet");
            return;
        }
        prodID = prodID.trim();

        try {
            Map<String, Integer> cart = getCart(session);
            int current = cart.getOrDefault(prodID, 0);

            switch (action) {

                case "remove":
                    cart.remove(prodID);
                    saveCart(session, cart);
                    response.sendRedirect("CartServlet");
                    return;

                case "dec":
                    if (current > 1) {
                        cart.put(prodID, current - 1);
                        saveCart(session, cart);
                    }
                    response.sendRedirect("CartServlet");
                    return;

                case "inc": {
                    Product p = productDAO.findById(prodID);
                    if (p == null) {
                        cart.remove(prodID);
                        saveCart(session, cart);
                        response.sendRedirect("CartServlet");
                        return;
                    }
                    if (current + 1 > p.getProdStock()) {
                        response.sendRedirect("CartServlet?err=stock");
                        return;
                    }
                    cart.put(prodID, current + 1);
                    saveCart(session, cart);
                    response.sendRedirect("CartServlet");
                    return;
                }

                default: {   // "add" atau "buy" dari halaman produk
                    int qty;
                    try {
                        qty = Integer.parseInt(request.getParameter("qty"));
                    } catch (NumberFormatException e) {
                        qty = 1;
                    }
                    if (qty < 1) qty = 1;

                    String back = "ProdViewServlet?id=" + prodID;

                    Product p = productDAO.findById(prodID);
                    if (p == null) {
                        response.sendRedirect("ShopServlet");
                        return;
                    }

                    int newQty = current + qty;
                    if (p.getProdStock() <= 0 || newQty > p.getProdStock()) {
                        response.sendRedirect(back + "&err=stock");
                        return;
                    }

                    cart.put(prodID, newQty);
                    saveCart(session, cart);

                    if ("buy".equals(action)) {
                        response.sendRedirect("CartServlet");
                    } else {
                        response.sendRedirect(back + "&added=1");
                    }
                }
            }

        } catch (SQLException e) {
            e.printStackTrace();
            throw new ServletException("Could not update cart: " + e.getMessage(), e);
        }
    }
}