package dao;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

import model.Voucher;
import util.DBConnection;

public class VoucherDAO {

    // 1. Ambil semua voucher (untuk halaman Admin)
    public List<Voucher> findAll() throws SQLException {
        List<Voucher> list = new ArrayList<>();
        String sql = "SELECT voucher_id, code, discount_type, discount_value, "
                   + "min_spend, expiry_date, is_active "
                   + "FROM voucher ORDER BY voucher_id DESC";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                list.add(mapVoucher(rs));
            }
        }
        return list;
    }

    // 2. Ambil voucher aktif & belum luput sahaja (untuk senarai di Checkout)
    public List<Voucher> findActiveForCustomer(boolean isFirstOrder) throws SQLException {
        List<Voucher> list = new ArrayList<>();
        String sql = "SELECT voucher_id, code, discount_type, discount_value, "
                   + "min_spend, expiry_date, is_active "
                   + "FROM voucher "
                   + "WHERE is_active = TRUE "
                   + "AND (expiry_date IS NULL OR expiry_date >= CURRENT_DATE) "
                   + "ORDER BY voucher_id ASC";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                Voucher v = mapVoucher(rs);
                String code = v.getCode().toUpperCase();

                // Sembunyikan voucher khas staff dari senarai pelanggan biasa
                if ("PETALPERK".equals(code)) {
                    continue;
                }
                // Sembunyikan WELCOME5 jika pelanggan dah pernah membuat pesanan
                if ("WELCOME5".equals(code) && !isFirstOrder) {
                    continue;
                }
                list.add(v);
            }
        }
        return list;
    }

    // 3. Cari voucher ikut ID (untuk butang Edit di halaman Admin)
    public Voucher findById(int id) throws SQLException {
        String sql = "SELECT voucher_id, code, discount_type, discount_value, "
                   + "min_spend, expiry_date, is_active "
                   + "FROM voucher WHERE voucher_id = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return mapVoucher(rs);
                }
            }
        }
        return null;
    }

    // 4. Cari voucher ikut kod (untuk semakan masa Checkout / Payment)
    public Voucher findByCode(String code) throws SQLException {
        String sql = "SELECT voucher_id, code, discount_type, discount_value, "
                   + "min_spend, expiry_date, is_active "
                   + "FROM voucher WHERE UPPER(code) = UPPER(?)";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, code.trim());
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return mapVoucher(rs);
                }
            }
        }
        return null;
    }

    // 5. Tambah voucher baru
    public void insert(Voucher v) throws SQLException {
        String sql = "INSERT INTO voucher "
                   + "(code, discount_type, discount_value, min_spend, expiry_date, is_active) "
                   + "VALUES (?, ?, ?, ?, ?, ?)";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, v.getCode().toUpperCase().trim());
            ps.setString(2, v.getDiscountType());
            ps.setBigDecimal(3, v.getDiscountValue());
            ps.setBigDecimal(4, v.getMinSpend() != null ? v.getMinSpend() : BigDecimal.ZERO);
            if (v.getExpiryDate() != null) {
                ps.setDate(5, v.getExpiryDate());
            } else {
                ps.setNull(5, Types.DATE);
            }
            ps.setBoolean(6, v.isActive());
            ps.executeUpdate();
        }
    }

    // 6. Kemas kini voucher sedia ada
    public void update(Voucher v) throws SQLException {
        String sql = "UPDATE voucher SET code = ?, discount_type = ?, discount_value = ?, "
                   + "min_spend = ?, expiry_date = ?, is_active = ? "
                   + "WHERE voucher_id = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, v.getCode().toUpperCase().trim());
            ps.setString(2, v.getDiscountType());
            ps.setBigDecimal(3, v.getDiscountValue());
            ps.setBigDecimal(4, v.getMinSpend() != null ? v.getMinSpend() : BigDecimal.ZERO);
            if (v.getExpiryDate() != null) {
                ps.setDate(5, v.getExpiryDate());
            } else {
                ps.setNull(5, Types.DATE);
            }
            ps.setBoolean(6, v.isActive());
            ps.setInt(7, v.getVoucherId());
            ps.executeUpdate();
        }
    }

    // 7. Padam voucher
    public void delete(int voucherId) throws SQLException {
        String sql = "DELETE FROM voucher WHERE voucher_id = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setInt(1, voucherId);
            ps.executeUpdate();
        }
    }

    // 8. Semak sama ada ini pembelian pertama pelanggan
    public boolean isFirstOrder(String custID) throws SQLException {
        String sql = "SELECT COUNT(*) FROM orders WHERE cust_id = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, custID);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return rs.getInt(1) == 0;
                }
            }
        }
        return true;
    }

    // Tukar satu baris ResultSet kepada objek Voucher
    private Voucher mapVoucher(ResultSet rs) throws SQLException {
        Voucher v = new Voucher();
        v.setVoucherId(rs.getInt("voucher_id"));
        v.setCode(rs.getString("code"));
        v.setDiscountType(rs.getString("discount_type"));
        v.setDiscountValue(rs.getBigDecimal("discount_value"));
        v.setMinSpend(rs.getBigDecimal("min_spend"));
        Date exp = rs.getDate("expiry_date");
        v.setExpiryDate(exp);
        v.setActive(rs.getBoolean("is_active"));
        return v;
    }
}