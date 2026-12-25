package dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

import model.Staff;
import util.DBConnection;

public class StaffMgmtDAO {

    private static final String ESC = " ESCAPE '\\' ";

    // status: "all", "active" or "inactive". q: search by ID, name or email.
    private String where(String status, String q) {
        List<String> c = new ArrayList<>();
        if ("active".equals(status)) {
            c.add("s.Staff_status = 'Active'");
        } else if ("inactive".equals(status)) {
            c.add("s.Staff_status = 'Inactive'");
        }
        if (q != null && !q.isEmpty()) {
            c.add("(LOWER(s.Staff_ID) LIKE ?" + ESC
                + " OR LOWER(s.Staff_name) LIKE ?" + ESC
                + " OR LOWER(s.Staff_email) LIKE ?" + ESC + ")");
        }
        return c.isEmpty() ? "" : "WHERE " + String.join(" AND ", c) + " ";
    }

    private int bindSearch(PreparedStatement ps, String q, int idx) throws SQLException {
        if (q == null || q.isEmpty()) return idx;
        String like = "%" + q.toLowerCase()
                .replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%";
        for (int i = 0; i < 3; i++) {
            ps.setString(idx++, like);
        }
        return idx;
    }

    public int count(String status, String q) throws SQLException {

        String sql = "SELECT COUNT(*) FROM staff s " + where(status, q);

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            bindSearch(ps, q, 1);

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    // Admins first, then staff by ID
    public List<Staff> list(String status, String q, int offset, int limit) throws SQLException {

        String sql = "SELECT s.Staff_ID, s.Staff_name, s.Staff_email, s.Staff_numHP, s.Staff_role, "
                   + "s.Staff_status, s.SUP_ID, sv.Staff_name AS Sup_Name "
                   + "FROM staff s LEFT JOIN staff sv ON sv.Staff_ID = s.SUP_ID "
                   + where(status, q)
                   + "ORDER BY CASE WHEN s.Staff_role = 'admin' THEN 0 ELSE 1 END, s.Staff_ID "
                   + "OFFSET ? ROWS FETCH NEXT ? ROWS ONLY";

        List<Staff> list = new ArrayList<>();

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            int idx = bindSearch(ps, q, 1);
            ps.setInt(idx++, offset);
            ps.setInt(idx, limit);

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Staff s = new Staff();
                    s.setStaffID(rs.getString("Staff_ID"));
                    s.setStaffName(rs.getString("Staff_name"));
                    s.setStaffEmail(rs.getString("Staff_email"));
                    s.setStaffNumHP(rs.getString("Staff_numHP"));
                    s.setStaffRole(rs.getString("Staff_role"));
                    s.setStaffStatus(rs.getString("Staff_status"));
                    s.setSupID(rs.getString("SUP_ID"));
                    s.setSupName(rs.getString("Sup_Name"));
                    list.add(s);
                }
            }
        }
        return list;
    }

    // Active ADMIN accounts only: admins are the only ones who can supervise staff
    public List<Staff> supervisorChoices() throws SQLException {

        String sql = "SELECT Staff_ID, Staff_name, Staff_role FROM staff "
                   + "WHERE Staff_status = 'Active' AND Staff_role = 'admin' ORDER BY Staff_name";

        List<Staff> list = new ArrayList<>();

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                Staff s = new Staff();
                s.setStaffID(rs.getString("Staff_ID"));
                s.setStaffName(rs.getString("Staff_name"));
                s.setStaffRole(rs.getString("Staff_role"));
                list.add(s);
            }
        }
        return list;
    }

    // True if this ID is an active admin (the only kind of account that can be a supervisor)
    public boolean isActiveAdmin(String staffID) throws SQLException {

        String sql = "SELECT 1 FROM staff WHERE Staff_ID = ? AND Staff_role = 'admin' AND Staff_status = 'Active'";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, staffID);

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    // An email is taken if any staff account uses it as a username or as an email
    public boolean usernameTaken(String email) throws SQLException {

        String sql = "SELECT 1 FROM staff WHERE LOWER(Staff_username) = LOWER(?) OR LOWER(Staff_email) = LOWER(?)";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, email);
            ps.setString(2, email);

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    // Create a staff account (role is always "staff"). Returns the new Staff_ID.
    // The caller has already checked that the supervisor is an active admin.
    public String add(String name, String email, String phone, String password, String supID) throws SQLException {

        String sql = "INSERT INTO staff (Staff_role, Staff_username, Staff_password, Staff_name, "
                   + "Staff_email, Staff_numHP, SUP_ID, Staff_status) "
                   + "VALUES ('staff', ?, ?, ?, ?, ?, ?, 'Active')";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql, new String[] { "staff_id" })) {

            ps.setString(1, email);
            ps.setString(2, password);
            ps.setString(3, name);
            ps.setString(4, email);
            ps.setString(5, phone);
            ps.setString(6, supID);
            ps.executeUpdate();

            try (ResultSet k = ps.getGeneratedKeys()) {
                k.next();
                return k.getString(1);
            }
        }
    }

    // Change the supervisor and/or status of a staff account.
    // Returns null on success, or an error message.
    public String update(String staffID, String newSupID, String newStatus) throws SQLException {

        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);

            try {
                // Load and lock the staff member being edited
                String role, curSup, curStatus;
                try (PreparedStatement ps = con.prepareStatement(
                        "SELECT Staff_role, SUP_ID, Staff_status FROM staff WHERE Staff_ID = ? FOR UPDATE")) {
                    ps.setString(1, staffID);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) {
                            con.rollback();
                            return "Staff member not found.";
                        }
                        role = rs.getString(1);
                        curSup = rs.getString(2);
                        curStatus = rs.getString(3);
                    }
                }

                if ("admin".equals(role)) {
                    con.rollback();
                    return "Admin accounts cannot be changed here.";
                }

                // Every staff member must have a supervisor
                if (newSupID == null) {
                    con.rollback();
                    return "Please select a supervisor.";
                }

                // Supervisor rules
                if (newSupID.equals(staffID)) {
                    con.rollback();
                    return "A staff member cannot supervise themselves.";
                }

                if (!newSupID.equals(curSup)) {
                    try (PreparedStatement ps = con.prepareStatement(
                            "SELECT Staff_status, Staff_role FROM staff WHERE Staff_ID = ?")) {
                        ps.setString(1, newSupID);
                        try (ResultSet rs = ps.executeQuery()) {
                            if (!rs.next()) {
                                con.rollback();
                                return "The chosen supervisor does not exist.";
                            }
                            if (!"Active".equals(rs.getString(1))) {
                                con.rollback();
                                return "The chosen supervisor is inactive.";
                            }
                            if (!"admin".equals(rs.getString(2))) {
                                con.rollback();
                                return "Please select an admin as the supervisor.";
                            }
                        }
                    }

                    // Walk up from the new supervisor: if we meet the staff member being edited, it would be a loop
                    try (PreparedStatement ps = con.prepareStatement(
                            "SELECT COUNT(*) FROM staff WHERE Staff_ID = ? "
                          + "START WITH Staff_ID = ? CONNECT BY NOCYCLE PRIOR SUP_ID = Staff_ID")) {
                        ps.setString(1, staffID);
                        ps.setString(2, newSupID);
                        try (ResultSet rs = ps.executeQuery()) {
                            rs.next();
                            if (rs.getInt(1) > 0) {
                                con.rollback();
                                return "That would create a loop: the chosen supervisor already reports to this staff member.";
                            }
                        }
                    }
                }

                // A staff member who still supervises active staff cannot be inactivated
                if ("Inactive".equals(newStatus) && !"Inactive".equals(curStatus)) {
                    try (PreparedStatement ps = con.prepareStatement(
                            "SELECT COUNT(*) FROM staff WHERE SUP_ID = ? AND Staff_status = 'Active'")) {
                        ps.setString(1, staffID);
                        try (ResultSet rs = ps.executeQuery()) {
                            rs.next();
                            int n = rs.getInt(1);
                            if (n > 0) {
                                con.rollback();
                                return "This staff member still supervises " + n
                                     + " active staff. Reassign them to another supervisor first.";
                            }
                        }
                    }
                }

                try (PreparedStatement ps = con.prepareStatement(
                        "UPDATE staff SET SUP_ID = ?, Staff_status = ? WHERE Staff_ID = ?")) {
                    ps.setString(1, newSupID);
                    ps.setString(2, newStatus);
                    ps.setString(3, staffID);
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