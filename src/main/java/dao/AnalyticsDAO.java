package dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;

import model.SalesStats;
import util.DBConnection;

public class AnalyticsDAO {

    public SalesStats load() throws SQLException {

        SalesStats s = new SalesStats();

        try (Connection con = DBConnection.getConnection()) {

            // ---- KPI: 30 hari terkini vs 30 hari sebelumnya ----
            double[] cur  = window(con, 30, 0);
            double[] prev = window(con, 60, 30);

            s.revenue    = cur[0];
            s.orders     = (int) cur[1];
            s.avgOrder   = s.orders > 0 ? s.revenue / s.orders : 0;
            s.repeatRate = cur[2] > 0 ? cur[3] * 100.0 / cur[2] : 0;

            s.revenuePrev    = prev[0];
            s.ordersPrev     = (int) prev[1];
            s.avgOrderPrev   = s.ordersPrev > 0 ? s.revenuePrev / s.ordersPrev : 0;
            s.repeatRatePrev = prev[2] > 0 ? prev[3] * 100.0 / prev[2] : 0;

            // ---- Revenue trend: 14 hari lepas (hari tanpa order = 0) ----
            Map<LocalDate, Double> byDay = new HashMap<>();
            String trendSql = "SELECT DATE(Order_Date) AS Order_Day, SUM(Order_Total) AS Day_Total "
                            + "FROM orders WHERE Order_Date >= CURRENT_DATE - 13 "
                            + "GROUP BY DATE(Order_Date)";
            try (PreparedStatement ps = con.prepareStatement(trendSql);
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    byDay.put(rs.getDate("Order_Day").toLocalDate(), rs.getDouble("Day_Total"));
                }
            }

            LocalDate today = LocalDate.now();
            DateTimeFormatter fmt = DateTimeFormatter.ofPattern("d MMM", Locale.ENGLISH);
            for (int i = 13; i >= 0; i--) {
                LocalDate d = today.minusDays(i);
                s.trendLabels.add(d.format(fmt));
                s.trendValues.add(byDay.getOrDefault(d, 0.0));
            }

            // ---- Top selling bulan ni (ikut kuantiti) ----
            String topSql = "SELECT p.Prod_name, SUM(op.OrProd_quantity) AS Sold "
                          + "FROM orderproduct op "
                          + "JOIN orders o  ON o.Order_ID = op.Order_ID "
                          + "JOIN product p ON p.Prod_ID  = op.Prod_ID "
                          + "WHERE o.Order_Date >= DATE_TRUNC('month', CURRENT_DATE) "
                          + "GROUP BY p.Prod_ID, p.Prod_name "
                          + "ORDER BY Sold DESC, p.Prod_name "
                          + "FETCH FIRST 8 ROWS ONLY";
            try (PreparedStatement ps = con.prepareStatement(topSql);
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    s.topLabels.add(rs.getString("Prod_name"));
                    s.topValues.add(rs.getInt("Sold"));
                }
            }
        }
        return s;
    }

    // Order dari (CURRENT_DATE - from) hingga (CURRENT_DATE - to).
    // Pulangkan { revenue, bilangan order, bilangan customer, bilangan repeat customer }
    private double[] window(Connection con, int from, int to) throws SQLException {

        double revenue = 0, orders = 0, customers = 0, repeat = 0;

        String sql = "SELECT COALESCE(SUM(Order_Total), 0), COUNT(*) FROM orders "
                   + "WHERE Order_Date >= CURRENT_DATE - ? AND Order_Date < CURRENT_DATE - ?";
        try (PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, from);
            ps.setInt(2, to);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    revenue = rs.getDouble(1);
                    orders  = rs.getInt(2);
                }
            }
        }

        // Repeat customer = customer yang order 2 kali atau lebih dalam tempoh yang sama
        String sql2 = "SELECT COUNT(*), COALESCE(SUM(CASE WHEN c >= 2 THEN 1 ELSE 0 END), 0) FROM ("
                    + "  SELECT Cust_ID, COUNT(*) AS c FROM orders "
                    + "  WHERE Order_Date >= CURRENT_DATE - ? AND Order_Date < CURRENT_DATE - ? "
                    + "  GROUP BY Cust_ID"
                    + ") AS sub";
        try (PreparedStatement ps = con.prepareStatement(sql2)) {
            ps.setInt(1, from);
            ps.setInt(2, to);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    customers = rs.getInt(1);
                    repeat    = rs.getInt(2);
                }
            }
        }
        return new double[] { revenue, orders, customers, repeat };
    }
}