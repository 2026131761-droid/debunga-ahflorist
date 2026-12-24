package dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.LinkedHashMap;
import java.util.Map;

import util.DBConnection;

public class CartDAO {

    // Baca cart customer: prodID -> kuantiti
    public Map<String, Integer> load(String custID) throws SQLException {
        String sql = "SELECT Prod_ID, Cart_Qty FROM cart WHERE Cust_ID = ? ORDER BY Prod_ID";
        Map<String, Integer> cart = new LinkedHashMap<>();

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setString(1, custID);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    cart.put(rs.getString("Prod_ID"), rs.getInt("Cart_Qty"));
                }
            }
        }
        return cart;
    }

    // Simpan semula seluruh cart customer
    public void save(String custID, Map<String, Integer> cart) throws SQLException {
        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);
            try (PreparedStatement del = con.prepareStatement("DELETE FROM cart WHERE Cust_ID = ?");
                 PreparedStatement ins = con.prepareStatement(
                         "INSERT INTO cart (Cust_ID, Prod_ID, Cart_Qty) VALUES (?, ?, ?)")) {

                del.setString(1, custID);
                del.executeUpdate();

                for (Map.Entry<String, Integer> e : cart.entrySet()) {
                    ins.setString(1, custID);
                    ins.setString(2, e.getKey());
                    ins.setInt(3, e.getValue());
                    ins.executeUpdate();
                }
                con.commit();
            } catch (SQLException ex) {
                con.rollback();
                throw ex;
            }
        }
    }

    // Buang satu produk dari cart (lepas order)
    public void remove(String custID, String prodID) throws SQLException {
        String sql = "DELETE FROM cart WHERE Cust_ID = ? AND Prod_ID = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setString(1, custID);
            ps.setString(2, prodID);
            ps.executeUpdate();
        }
    }
}