package dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import model.Order;
import model.OrderLine;
import util.DBConnection;

public class PurchaseDAO {

    // All orders of one customer with the products in each order.
    // status = null for all, or "Pending" / "Completed" / "Delivered".
    public List<Order> findByCustomer(String custID, String status) throws SQLException {

        String sql = "SELECT o.Order_ID, o.Order_Date, o.Order_reqDate, o.Order_reqTime, o.Order_details, "
                   + "o.Order_deliveredAt, "
                   + "o.Order_Total, o.Order_status, o.Order_quantity, c.Cust_address, "
                   + "op.Prod_ID, op.ORPROD_Quantity, p.Prod_name, p.Prod_price, "
                   + "CASE WHEN p.Prod_Image IS NULL THEN NULL ELSE p.Prod_ID END AS Img_Key, "
                   + "CASE WHEN op.Rev_ID IS NOT NULL THEN 1 ELSE 0 END AS Reviewed "
                   + "FROM orders o "
                   + "JOIN customer c ON c.Cust_ID = o.Cust_ID "
                   + "JOIN orderproduct op ON op.Order_ID = o.Order_ID "
                   + "JOIN product p ON p.Prod_ID = op.Prod_ID "
                   + "WHERE o.Cust_ID = ? "
                   + (status != null ? "AND o.Order_status = ? " : "")
                   + "ORDER BY o.Order_Date DESC, o.Order_ID DESC, p.Prod_name";

        Map<String, Order> orders = new LinkedHashMap<>();

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, custID);
            if (status != null) {
                ps.setString(2, status);
            }

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String orderID = rs.getString("Order_ID");

                    Order o = orders.get(orderID);
                    if (o == null) {
                        o = new Order();
                        o.setOrderID(orderID);
                        o.setOrderDate(rs.getTimestamp("Order_Date"));
                        o.setReqDate(rs.getDate("Order_reqDate"));
                        o.setReqTime(rs.getString("Order_reqTime"));
                        o.setDeliveredAt(rs.getTimestamp("Order_deliveredAt"));
                        o.setDetails(rs.getString("Order_details"));
                        o.setTotal(rs.getDouble("Order_Total"));
                        o.setStatus(rs.getString("Order_status"));
                        o.setQuantity(rs.getInt("Order_quantity"));
                        o.setCustAddress(rs.getString("Cust_address"));
                        o.setCustID(custID);
                        orders.put(orderID, o);
                    }

                    OrderLine line = new OrderLine();
                    line.setProdID(rs.getString("Prod_ID"));
                    line.setProdName(rs.getString("Prod_name"));
                    line.setProdImage(rs.getString("Img_Key"));
                    line.setQuantity(rs.getInt("ORPROD_Quantity"));
                    line.setPrice(rs.getDouble("Prod_price"));
                    line.setReviewed(rs.getInt("Reviewed") == 1);
                    o.getLines().add(line);
                }
            }
        }
        return new ArrayList<>(orders.values());
    }
}