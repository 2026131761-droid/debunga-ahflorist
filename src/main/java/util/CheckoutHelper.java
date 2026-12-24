package util;

import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import dao.ProductDAO;
import jakarta.servlet.http.HttpSession;
import model.CartItem;
import model.Product;

public class CheckoutHelper {

    public static final double SHIPPING_FEE = 30.00;

    // Item yang dipilih dalam cart (checkoutIDs) beserta kuantiti dari bakul
    @SuppressWarnings("unchecked")
    public static List<CartItem> selectedItems(HttpSession session) throws SQLException {

        List<String> ids = (List<String>) session.getAttribute("checkoutIDs");
        Map<String, Integer> cart = (Map<String, Integer>) session.getAttribute("cart");

        List<CartItem> items = new ArrayList<>();
        if (ids == null || cart == null) return items;

        ProductDAO dao = new ProductDAO();
        for (String id : ids) {
            Integer qty = cart.get(id);
            if (qty == null) continue;                       // bukan dalam bakul
            Product p = dao.findById(id);
            if (p == null || p.getProdStock() <= 0) continue;
            items.add(new CartItem(p, Math.min(qty, p.getProdStock())));
        }
        return items;
    }

    public static double subtotal(List<CartItem> items) {
        double sum = 0;
        for (CartItem ci : items) sum += ci.getSubtotal();
        return Math.round(sum * 100) / 100.0;
    }

    public static double total(List<CartItem> items) {
        return Math.round((subtotal(items) + SHIPPING_FEE) * 100) / 100.0;
    }
}