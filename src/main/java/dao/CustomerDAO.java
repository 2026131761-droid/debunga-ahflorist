package dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

import model.Customer;
import util.DBConnection;

public class CustomerDAO {

    // Pulangkan Customer kalau (email ATAU username) + password betul, null kalau salah
    public Customer login(String identifier, String password) throws SQLException {

        String sql = "SELECT Cust_ID, Cust_username, Cust_password, Cust_email, "
                   + "Cust_name, Cust_numHP, Cust_address "
                   + "FROM customer "
                   + "WHERE (LOWER(Cust_username) = LOWER(?) OR LOWER(Cust_email) = LOWER(?)) "
                   + "AND Cust_password = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, identifier);
            ps.setString(2, identifier);
            ps.setString(3, password);

            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return mapCustomer(rs);
                }
            }
        }
        return null;
    }

    // Cari customer ikut Cust_ID, pulangkan null kalau tak jumpa
    public Customer findById(String custID) throws SQLException {

        String sql = "SELECT Cust_ID, Cust_username, Cust_password, Cust_email, "
                   + "Cust_name, Cust_numHP, Cust_address "
                   + "FROM customer WHERE Cust_ID = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, custID);

            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return mapCustomer(rs);
                }
            }
        }
        return null;
    }

    // Semak sama ada email ni dah didaftarkan
    public boolean emailExists(String email) throws SQLException {

        String sql = "SELECT 1 FROM customer WHERE LOWER(Cust_email) = LOWER(?)";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, email);

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    // Daftar customer baru. Cust_ID dijana oleh trigger (CUS0001, CUS0002, ...)
    public void register(Customer c) throws SQLException {

        String sql = "INSERT INTO customer "
                   + "(Cust_username, Cust_password, Cust_email, Cust_name, Cust_numHP, Cust_address) "
                   + "VALUES (?, ?, ?, ?, ?, ?)";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, c.getCustUsername());
            ps.setString(2, c.getCustPassword());
            ps.setString(3, c.getCustEmail());
            ps.setString(4, c.getCustName());
            ps.setString(5, c.getCustNumHP());
            ps.setString(6, c.getCustAddress());
            ps.executeUpdate();
        }
    }

    // Username ni dah dipakai oleh customer lain?
    public boolean usernameUsedByOther(String username, String custID) throws SQLException {

        String sql = "SELECT 1 FROM customer WHERE LOWER(Cust_username) = LOWER(?) AND Cust_ID <> ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, username);
            ps.setString(2, custID);

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    // Email ni dah dipakai oleh customer lain?
    public boolean emailUsedByOther(String email, String custID) throws SQLException {

        String sql = "SELECT 1 FROM customer WHERE LOWER(Cust_email) = LOWER(?) AND Cust_ID <> ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, email);
            ps.setString(2, custID);

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    // Kemas kini profil termasuk username
    public void updateProfile(Customer c) throws SQLException {

        String sql = "UPDATE customer SET Cust_name = ?, Cust_numHP = ?, Cust_email = ?, "
                   + "Cust_username = ?, Cust_address = ? WHERE Cust_ID = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, c.getCustName());
            ps.setString(2, c.getCustNumHP());
            ps.setString(3, c.getCustEmail());
            ps.setString(4, c.getCustUsername());
            ps.setString(5, c.getCustAddress());
            ps.setString(6, c.getCustID());
            ps.executeUpdate();
        }
    }

    // Tukar satu baris ResultSet jadi objek Customer
    private Customer mapCustomer(ResultSet rs) throws SQLException {
        Customer c = new Customer();
        c.setCustID(rs.getString("Cust_ID"));
        c.setCustUsername(rs.getString("Cust_username"));
        c.setCustPassword(rs.getString("Cust_password"));
        c.setCustEmail(rs.getString("Cust_email"));
        c.setCustName(rs.getString("Cust_name"));
        c.setCustNumHP(rs.getString("Cust_numHP"));
        c.setCustAddress(rs.getString("Cust_address"));
        return c;
    }
}