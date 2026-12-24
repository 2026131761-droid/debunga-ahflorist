package dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

import model.Staff;
import util.DBConnection;

public class StaffDAO {

    private static final String SELECT_COLS =
            "SELECT Staff_ID, Staff_role, Staff_username, Staff_password, Staff_name, "
          + "Staff_email, Staff_numHP, Staff_address, Staff_hiredate, Staff_status, SUP_ID "
          + "FROM staff ";

    // Turns the current row of a ResultSet into a Staff object (one place, used by every query)
    private Staff mapRow(ResultSet rs) throws SQLException {
        Staff s = new Staff();
        s.setStaffID(rs.getString("Staff_ID"));
        s.setStaffRole(rs.getString("Staff_role"));
        s.setStaffUsername(rs.getString("Staff_username"));
        s.setStaffPassword(rs.getString("Staff_password"));
        s.setStaffName(rs.getString("Staff_name"));
        s.setStaffEmail(rs.getString("Staff_email"));
        s.setStaffNumHP(rs.getString("Staff_numHP"));
        s.setStaffAddress(rs.getString("Staff_address"));
        s.setStaffDate(rs.getDate("Staff_hiredate"));
        s.setStaffStatus(rs.getString("Staff_status"));
        s.setSupID(rs.getString("SUP_ID"));
        return s;
    }

    // Returns the Staff (staff or admin) if the email OR username and password are correct, otherwise null.
    // The caller must check getStaffStatus(): an inactive account cannot log in.
    public Staff login(String identifier, String password) throws SQLException {

        String sql = SELECT_COLS
                   + "WHERE (LOWER(Staff_email) = LOWER(?) OR LOWER(Staff_username) = LOWER(?)) "
                   + "AND Staff_password = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, identifier);
            ps.setString(2, identifier);
            ps.setString(3, password);

            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return mapRow(rs);
                }
            }
        }
        return null;
    }

    // True if the account exists and is Active
    public boolean isActive(String staffID) throws SQLException {

        String sql = "SELECT 1 FROM staff WHERE Staff_ID = ? AND Staff_status = 'Active'";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, staffID);

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    // ===================== Used by StaffProfileServlet =====================

    // Returns the Staff with this ID, or null if not found
    public Staff findById(String staffID) throws SQLException {

        String sql = SELECT_COLS + "WHERE Staff_ID = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, staffID);

            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return mapRow(rs);
                }
            }
        }
        return null;
    }

    // True if the given email or username is already used by ANOTHER staff
    // (excludeStaffID is the staff who is editing, so keeping their own value is allowed)
    public boolean identifierTaken(String identifier, String excludeStaffID) throws SQLException {

        String sql = "SELECT 1 FROM staff "
                   + "WHERE (LOWER(Staff_email) = LOWER(?) OR LOWER(Staff_username) = LOWER(?)) "
                   + "AND Staff_ID <> ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, identifier);
            ps.setString(2, identifier);
            ps.setString(3, excludeStaffID);

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    // True if the password is correct for this staff (used before changing profile / password)
    public boolean passwordMatches(String staffID, String password) throws SQLException {

        String sql = "SELECT 1 FROM staff WHERE Staff_ID = ? AND Staff_password = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, staffID);
            ps.setString(2, password);

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    // Updates the profile of one staff. address may be null (the column is nullable).
    // newPassword may be null: then the password is left unchanged.
    // Returns true if a row was updated.
    public boolean updateProfile(String staffID, String username, String name,
                                 String email, String numHP, String address,
                                 String newPassword) throws SQLException {

        boolean changePw = (newPassword != null && !newPassword.isEmpty());

        String sql = "UPDATE staff SET Staff_username = ?, Staff_name = ?, Staff_email = ?, "
                   + "Staff_numHP = ?, Staff_address = ?"
                   + (changePw ? ", Staff_password = ?" : "")
                   + " WHERE Staff_ID = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            int i = 1;
            ps.setString(i++, username);
            ps.setString(i++, name);
            ps.setString(i++, email);
            ps.setString(i++, numHP);
            ps.setString(i++, address);            // null is fine, stored as NULL
            if (changePw) {
                ps.setString(i++, newPassword);
            }
            ps.setString(i, staffID);

            return ps.executeUpdate() > 0;
        }
    }
}