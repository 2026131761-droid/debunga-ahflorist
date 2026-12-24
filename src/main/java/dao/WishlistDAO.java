package dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

import model.Product;
import util.DBConnection;

public class WishlistDAO {

    public boolean isWished(String custID, String prodID) throws SQLException {

        String sql = "SELECT 1 FROM wishlist WHERE Cust_ID = ? AND Prod_ID = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, custID);
            ps.setString(2, prodID);

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    // Kalau dah ada dalam wishlist, buang. Kalau belum, tambah.
    public void toggle(String custID, String prodID) throws SQLException {

        try (Connection con = DBConnection.getConnection()) {

            boolean exists;
            try (PreparedStatement ps = con.prepareStatement(
                    "SELECT 1 FROM wishlist WHERE Cust_ID = ? AND Prod_ID = ?")) {
                ps.setString(1, custID);
                ps.setString(2, prodID);
                try (ResultSet rs = ps.executeQuery()) {
                    exists = rs.next();
                }
            }

            String sql = exists
                    ? "DELETE FROM wishlist WHERE Cust_ID = ? AND Prod_ID = ?"
                    : "INSERT INTO wishlist (Cust_ID, Prod_ID) VALUES (?, ?)";

            try (PreparedStatement ps = con.prepareStatement(sql)) {
                ps.setString(1, custID);
                ps.setString(2, prodID);
                ps.executeUpdate();
            }
        }
    }

    // Semua produk dalam wishlist customer, yang terbaru ditambah dulu
    public List<Product> findProducts(String custID) throws SQLException {

        String sql = "SELECT p.Prod_ID, p.Prod_name, p.Prod_Category, p.Prod_Price, p.Prod_Stock, "
        		   + "p.Prod_size, p.Prod_Status, p.Prod_Description, "
                   + "CASE WHEN p.Prod_Image IS NULL THEN NULL ELSE p.Prod_ID END AS Img_Key "
                   + "FROM wishlist w JOIN product p ON p.Prod_ID = w.Prod_ID "
                   + "WHERE w.Cust_ID = ? "
                   + "ORDER BY w.Wish_date DESC, p.Prod_name";

        List<Product> list = new ArrayList<>();

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, custID);

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Product p = new Product();
                    p.setProdID(rs.getString("Prod_ID"));
                    p.setProdName(rs.getString("Prod_name"));
                    p.setProdCategory(rs.getString("Prod_Category"));
                    p.setProdPrice(rs.getDouble("Prod_Price"));
                    p.setProdStock(rs.getInt("Prod_Stock"));
                    p.setProdSize(rs.getString("Prod_size"));
                    p.setProdStatus(rs.getString("Prod_Status"));
                    p.setProdDescription(rs.getString("Prod_Description"));
                    p.setProdImage(rs.getString("Img_Key"));
                    list.add(p);
                }
            }
        }
        return list;
    }
}