package dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

import model.Review;
import util.DBConnection;

// New schema: REVIEW has no Order_ID / Prod_ID any more.
// Each purchased item (ORDERPRODUCT) points to its review through ORDERPRODUCT.Rev_ID.
public class ReviewDAO {

    // Reviews of one product, newest first. The reviewer is found through the order.
    // Every review belongs to a purchase, so every review is a verified purchase.
    public List<Review> findByProduct(String prodID, int limit) throws SQLException {

        String sql = "SELECT r.Rev_ID, r.Rev_Text, r.Rev_Rating, r.Rev_Date, o.Cust_ID, c.Cust_name "
                   + "FROM review r "
                   + "JOIN orderproduct op ON op.Rev_ID   = r.Rev_ID "
                   + "JOIN orders o        ON o.Order_ID  = op.Order_ID "
                   + "JOIN customer c      ON c.Cust_ID   = o.Cust_ID "
                   + "WHERE op.Prod_ID = ? "
                   + "ORDER BY r.Rev_Date DESC, r.Rev_ID DESC "
                   + "FETCH FIRST ? ROWS ONLY";

        List<Review> list = new ArrayList<>();

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, prodID);
            ps.setInt(2, limit);

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Review r = new Review();
                    r.setRevID(rs.getString("Rev_ID"));
                    r.setRevText(rs.getString("Rev_Text"));
                    r.setRevRating(rs.getInt("Rev_Rating"));
                    r.setRevDate(rs.getTimestamp("Rev_Date"));
                    r.setCustID(rs.getString("Cust_ID"));
                    r.setCustName(rs.getString("Cust_name"));
                    r.setProdID(prodID);
                    r.setVerified(true);
                    list.add(r);
                }
            }
        }
        return list;
    }

    // Best recent reviews for the homepage (4 stars and above), with the customer's name
    public List<Review> findForHome(int limit) throws SQLException {

        String sql = "SELECT r.Rev_ID, r.Rev_Text, r.Rev_Rating, r.Rev_Date, op.Prod_ID, o.Cust_ID, c.Cust_name "
                   + "FROM review r "
                   + "JOIN orderproduct op ON op.Rev_ID  = r.Rev_ID "
                   + "JOIN orders o        ON o.Order_ID = op.Order_ID "
                   + "JOIN customer c      ON c.Cust_ID  = o.Cust_ID "
                   + "WHERE r.Rev_Rating >= 4 "
                   + "ORDER BY r.Rev_Rating DESC, r.Rev_Date DESC, r.Rev_ID DESC "
                   + "FETCH FIRST ? ROWS ONLY";

        List<Review> list = new ArrayList<>();

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setInt(1, limit);

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Review r = new Review();
                    r.setRevID(rs.getString("Rev_ID"));
                    r.setRevText(rs.getString("Rev_Text"));
                    r.setRevRating(rs.getInt("Rev_Rating"));
                    r.setRevDate(rs.getTimestamp("Rev_Date"));
                    r.setCustID(rs.getString("Cust_ID"));
                    r.setCustName(rs.getString("Cust_name"));
                    r.setProdID(rs.getString("Prod_ID"));
                    r.setVerified(true);
                    list.add(r);
                }
            }
        }
        return list;
    }

    // Returns { average rating, number of reviews } for one product
    public double[] summary(String prodID) throws SQLException {

        String sql = "SELECT COALESCE(AVG(r.Rev_Rating), 0), COUNT(*) "
                   + "FROM review r JOIN orderproduct op ON op.Rev_ID = r.Rev_ID "
                   + "WHERE op.Prod_ID = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, prodID);

            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return new double[] { rs.getDouble(1), rs.getInt(2) };
                }
            }
        }
        return new double[] { 0, 0 };
    }

    // Finds a delivered order of this customer that contains the product and has not been reviewed yet
    // (its OrderProduct row still has an empty Rev_ID).
    // If orderID is given, only that order is checked. Returns the Order_ID, or null if there is none.
    public String findReviewableOrder(String custID, String prodID, String orderID) throws SQLException {

        String sql = "SELECT o.Order_ID FROM orders o "
                   + "JOIN orderproduct op ON op.Order_ID = o.Order_ID "
                   + "WHERE o.Cust_ID = ? AND op.Prod_ID = ? AND o.Order_status = 'Delivered' "
                   + "AND op.Rev_ID IS NULL "
                   + (orderID != null ? "AND o.Order_ID = ? " : "")
                   + "ORDER BY o.Order_Date DESC, o.Order_ID DESC "
                   + "FETCH FIRST 1 ROWS ONLY";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            int i = 1;
            ps.setString(i++, custID);
            ps.setString(i++, prodID);
            if (orderID != null) {
                ps.setString(i, orderID);
            }

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getString(1) : null;
            }
        }
    }

    // Adds a review for one purchased item and links it to that OrderProduct row.
    // Both steps run in one transaction. Rev_ID is generated by the trigger.
    public void add(String orderID, String prodID, int rating, String text) throws SQLException {

        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);

            try {
                // 1. The review itself
                String revID;
                try (PreparedStatement ps = con.prepareStatement(
                        "INSERT INTO review (Rev_Text, Rev_Rating) VALUES (?, ?)",
                        new String[] { "REV_ID" })) {
                    ps.setString(1, text);
                    ps.setInt(2, rating);
                    ps.executeUpdate();
                    try (ResultSet k = ps.getGeneratedKeys()) {
                        k.next();
                        revID = k.getString(1);
                    }
                }

                // 2. Link it to the purchased item (only if that item has no review yet)
                int linked;
                try (PreparedStatement ps = con.prepareStatement(
                        "UPDATE orderproduct SET Rev_ID = ? "
                      + "WHERE Order_ID = ? AND Prod_ID = ? AND Rev_ID IS NULL")) {
                    ps.setString(1, revID);
                    ps.setString(2, orderID);
                    ps.setString(3, prodID);
                    linked = ps.executeUpdate();
                }

                if (linked == 0) {
                    // Already reviewed (for example a double click). Error code 1 is treated as "not allowed" by ReviewServlet.
                    throw new SQLException("This purchase has already been reviewed.", "23000", 1);
                }

                con.commit();

            } catch (SQLException e) {
                con.rollback();
                throw e;
            }
        }
    }
}