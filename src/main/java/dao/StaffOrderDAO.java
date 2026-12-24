package dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import model.OrderLine;
import model.OrderRow;
import util.DBConnection;

public class StaffOrderDAO {

    private static final String ESC = " ESCAPE '\\' ";
    private static final int SEARCH_TERMS = 4;

    // Search by order ID, customer name, bouquet name or payment reference
    private String where(String q) {
        if (q == null || q.isEmpty()) return "";
        return "WHERE (LOWER(o.Order_ID) LIKE ?" + ESC
             + " OR LOWER(c.Cust_name) LIKE ?" + ESC
             + " OR EXISTS (SELECT 1 FROM orderproduct op JOIN product p ON p.Prod_ID = op.Prod_ID "
             + "WHERE op.Order_ID = o.Order_ID AND LOWER(p.Prod_name) LIKE ?" + ESC + ")"
             + " OR EXISTS (SELECT 1 FROM payment pm "
             + "WHERE pm.Order_ID = o.Order_ID AND LOWER(pm.Pay_reference) LIKE ?" + ESC + ")) ";
    }

    private int bindSearch(PreparedStatement ps, String q, int idx) throws SQLException {
        if (q == null || q.isEmpty()) return idx;
        String like = "%" + q.toLowerCase()
                .replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%";
        for (int i = 0; i < SEARCH_TERMS; i++) {
            ps.setString(idx++, like);
        }
        return idx;
    }

    // { new today, in progress, delivered }
    public int[] counters() throws SQLException {

        String sql = "SELECT "
                   + "SUM(CASE WHEN Order_Date >= CURRENT_DATE THEN 1 ELSE 0 END), "
                   + "SUM(CASE WHEN Order_status <> 'Delivered' THEN 1 ELSE 0 END), "
                   + "SUM(CASE WHEN Order_status = 'Delivered' THEN 1 ELSE 0 END) "
                   + "FROM orders";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {

            if (rs.next()) {
                return new int[] { rs.getInt(1), rs.getInt(2), rs.getInt(3) };
            }
        }
        return new int[] { 0, 0, 0 };
    }

    public int count(String q) throws SQLException {

        String sql = "SELECT COUNT(*) FROM orders o JOIN customer c ON c.Cust_ID = o.Cust_ID " + where(q);

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            bindSearch(ps, q, 1);

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    // One page of orders: not-yet-delivered first, then newest first
    public List<OrderRow> list(String q, int offset, int limit) throws SQLException {

        String sql = "SELECT o.Order_ID, c.Cust_name, o.Order_reqDate, o.Order_reqTime, o.Order_status "
                   + "FROM orders o JOIN customer c ON c.Cust_ID = o.Cust_ID "
                   + where(q)
                   + "ORDER BY CASE WHEN o.Order_status = 'Delivered' THEN 1 ELSE 0 END, "
                   + "o.Order_Date DESC, o.Order_ID DESC "
                   + "OFFSET ? ROWS FETCH NEXT ? ROWS ONLY";

        Map<String, OrderRow> rows = new LinkedHashMap<>();

        try (Connection con = DBConnection.getConnection()) {

            try (PreparedStatement ps = con.prepareStatement(sql)) {
                int idx = bindSearch(ps, q, 1);
                ps.setInt(idx++, offset);
                ps.setInt(idx, limit);

                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        OrderRow r = new OrderRow();
                        r.setOrderID(rs.getString("Order_ID"));
                        r.setCustName(rs.getString("Cust_name"));
                        r.setReqDate(rs.getDate("Order_reqDate"));
                        r.setReqTime(rs.getString("Order_reqTime"));
                        r.setStatus(rs.getString("Order_status"));
                        rows.put(r.getOrderID(), r);
                    }
                }
            }

            if (rows.isEmpty()) return new ArrayList<>();

            // "?,?,?" placeholders for the orders on this page
            StringBuilder in = new StringBuilder();
            for (int i = 0; i < rows.size(); i++) {
                in.append(i == 0 ? "?" : ",?");
            }

            // Items for the orders on this page
            String itemSql = "SELECT op.Order_ID, op.Prod_ID, op.OrProd_quantity, p.Prod_name "
                           + "FROM orderproduct op JOIN product p ON p.Prod_ID = op.Prod_ID "
                           + "WHERE op.Order_ID IN (" + in + ") ORDER BY p.Prod_name";

            try (PreparedStatement ps = con.prepareStatement(itemSql)) {
                int i = 1;
                for (String id : rows.keySet()) {
                    ps.setString(i++, id);
                }
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        OrderLine l = new OrderLine();
                        l.setProdID(rs.getString("Prod_ID"));
                        l.setProdName(rs.getString("Prod_name"));
                        l.setQuantity(rs.getInt("OrProd_quantity"));
                        rows.get(rs.getString("Order_ID")).getLines().add(l);
                    }
                }
            }

            // Payment for the orders on this page (if an order has more than one, the latest one wins)
            String paySql = "SELECT Order_ID, Pay_method, Pay_status, Pay_reference, Pay_amount "
                          + "FROM payment WHERE Order_ID IN (" + in + ") ORDER BY Pay_ID";

            try (PreparedStatement ps = con.prepareStatement(paySql)) {
                int i = 1;
                for (String id : rows.keySet()) {
                    ps.setString(i++, id);
                }
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        OrderRow r = rows.get(rs.getString("Order_ID"));
                        r.setPayMethod(rs.getString("Pay_method"));
                        r.setPayStatus(rs.getString("Pay_status"));
                        r.setPayReference(rs.getString("Pay_reference"));
                        r.setPayAmount(rs.getDouble("Pay_amount"));
                    }
                }
            }
        }
        return new ArrayList<>(rows.values());
    }

    private int rank(String status) {
        if ("Pending".equals(status))   return 0;
        if ("Completed".equals(status)) return 1;
        if ("Delivered".equals(status)) return 2;
        return -1;
    }

    // Move an order forward. Returns null on success, or an error message.
    public String updateStatus(String orderID, String newStatus, String staffID) throws SQLException {

        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);

            try {
                String current;
                try (PreparedStatement ps = con.prepareStatement(
                        "SELECT Order_status FROM orders WHERE Order_ID = ? FOR UPDATE")) {
                    ps.setString(1, orderID);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) {
                            con.rollback();
                            return "Order not found.";
                        }
                        current = rs.getString(1);
                    }
                }

                if (rank(newStatus) <= rank(current)) {
                    con.rollback();
                    return "Order status can only move forward.";
                }

                try (PreparedStatement ps = con.prepareStatement(
                        "UPDATE orders SET Order_status = ?, Staff_ID = COALESCE(Staff_ID, ?) WHERE Order_ID = ?")) {
                    ps.setString(1, newStatus);
                    ps.setString(2, staffID);
                    ps.setString(3, orderID);
                    ps.executeUpdate();
                }

                con.commit();
                return null;

            } catch (SQLException e) {
                con.rollback();
                throw e;
            }
        }
    }
}