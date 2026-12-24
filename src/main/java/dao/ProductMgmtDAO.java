package dao;

import java.io.ByteArrayInputStream;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

import model.Artificial;
import model.Fresh;
import model.Product;
import util.DBConnection;

public class ProductMgmtDAO {

    private static final String ESC = " ESCAPE '\\' ";

    private static final String JOINS =
            "FROM product p "
          + "LEFT JOIN fresh f ON f.Prod_ID = p.Prod_ID "
          + "LEFT JOIN artificial a ON a.Prod_ID = p.Prod_ID ";

    private static final String SELECT_BASE =
            "SELECT p.Prod_ID, p.Prod_name, p.Prod_Category, p.Prod_Price, p.Prod_Stock, "
          + "p.Prod_size, p.Prod_Status, p.Prod_Description, p.Prod_Colour, "
          + "CASE WHEN p.Prod_Image IS NULL THEN NULL ELSE p.Prod_ID END AS Img_Key, "
          + "f.Fresh_type, a.ART_material "
          + JOINS;

    // type: "all", "fresh" or "artificial". q: search by product ID or name.
    private String where(String type, String q) {
        List<String> c = new ArrayList<>();
        if ("fresh".equals(type)) {
            c.add("f.Prod_ID IS NOT NULL");
        } else if ("artificial".equals(type)) {
            c.add("a.Prod_ID IS NOT NULL");
        }
        if (q != null && !q.isEmpty()) {
            c.add("(LOWER(p.Prod_ID) LIKE ?" + ESC + " OR LOWER(p.Prod_name) LIKE ?" + ESC + ")");
        }
        return c.isEmpty() ? "" : "WHERE " + String.join(" AND ", c) + " ";
    }

    private int bindSearch(PreparedStatement ps, String q, int idx) throws SQLException {
        if (q == null || q.isEmpty()) return idx;
        String like = "%" + q.toLowerCase()
                .replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%";
        ps.setString(idx++, like);
        ps.setString(idx++, like);
        return idx;
    }

    public int count(String type, String q) throws SQLException {

        String sql = "SELECT COUNT(*) " + JOINS + where(type, q);

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            bindSearch(ps, q, 1);

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    public List<Product> list(String type, String q, int offset, int limit) throws SQLException {

        String sql = SELECT_BASE + where(type, q)
                   + "ORDER BY p.Prod_ID DESC OFFSET ? ROWS FETCH NEXT ? ROWS ONLY";

        List<Product> list = new ArrayList<>();

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            int idx = bindSearch(ps, q, 1);
            ps.setInt(idx++, offset);
            ps.setInt(idx, limit);

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRow(rs));
                }
            }
        }
        return list;
    }

    public Product find(String prodID) throws SQLException {

        String sql = SELECT_BASE + "WHERE p.Prod_ID = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, prodID);

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapRow(rs) : null;
            }
        }
    }

    private Product mapRow(ResultSet rs) throws SQLException {

        Product p;
        if ("Fresh".equals(rs.getString("Prod_Category"))) {
            Fresh f = new Fresh();
            f.setFreshType(rs.getString("Fresh_type"));
            p = f;
        } else {
            Artificial a = new Artificial();
            a.setArtMaterial(rs.getString("ART_material"));
            p = a;
        }

        p.setProdID(rs.getString("Prod_ID"));
        p.setProdName(rs.getString("Prod_name"));
        p.setProdCategory(rs.getString("Prod_Category"));
        p.setProdPrice(rs.getDouble("Prod_Price"));
        p.setProdStock(rs.getInt("Prod_Stock"));
        p.setProdSize(rs.getString("Prod_size"));
        p.setProdStatus(rs.getString("Prod_Status"));
        p.setProdDescription(rs.getString("Prod_Description"));
        p.setProdColour(rs.getString("Prod_Colour"));
        p.setProdImage(rs.getString("Img_Key"));
        return p;
    }

    // Insert into Product and into Fresh or Artificial in one transaction. Returns the new Prod_ID.
    // image may be null (no picture).
    public String insert(Product p, byte[] image) throws SQLException {

        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);

            try {
                String id;
                String sql = "INSERT INTO product (Prod_name, Prod_Category, Prod_Price, Prod_Stock, "
                           + "Prod_size, Prod_Description, Prod_Colour, Prod_Image) "
                           + "VALUES (?, ?, ?, ?, ?, ?, ?, ?)";

                try (PreparedStatement ps = con.prepareStatement(sql, new String[] { "PROD_ID" })) {
                    ps.setString(1, p.getProdName());
                    ps.setString(2, p.getProdCategory());
                    ps.setDouble(3, p.getProdPrice());
                    ps.setInt(4, p.getProdStock());
                    ps.setString(5, p.getProdSize());
                    ps.setString(6, p.getProdDescription());
                    ps.setString(7, p.getProdColour());
                    if (image != null) {
                        ps.setBinaryStream(8, new ByteArrayInputStream(image), image.length);
                    } else {
                        ps.setNull(8, Types.BLOB);
                    }
                    ps.executeUpdate();

                    try (ResultSet k = ps.getGeneratedKeys()) {
                        k.next();
                        id = k.getString(1);
                    }
                }

                if (p instanceof Fresh) {
                    try (PreparedStatement ps = con.prepareStatement(
                            "INSERT INTO fresh (Prod_ID, Fresh_type) VALUES (?, ?)")) {
                        ps.setString(1, id);
                        ps.setString(2, ((Fresh) p).getFreshType());
                        ps.executeUpdate();
                    }
                } else if (p instanceof Artificial) {
                    try (PreparedStatement ps = con.prepareStatement(
                            "INSERT INTO artificial (Prod_ID, ART_material) VALUES (?, ?)")) {
                        ps.setString(1, id);
                        ps.setString(2, ((Artificial) p).getArtMaterial());
                        ps.executeUpdate();
                    }
                }

                con.commit();
                return id;

            } catch (SQLException e) {
                con.rollback();
                throw e;
            }
        }
    }

    // Update Product and its Fresh / Artificial row. The category is never changed.
    // newImage == null keeps the current picture.
    public void update(Product p, byte[] newImage) throws SQLException {

        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);

            try {
                String sql = "UPDATE product SET Prod_name = ?, Prod_Price = ?, Prod_Stock = ?, "
                           + "Prod_size = ?, Prod_Description = ?, Prod_Colour = ?"
                           + (newImage != null ? ", Prod_Image = ?" : "")
                           + " WHERE Prod_ID = ?";

                try (PreparedStatement ps = con.prepareStatement(sql)) {
                    int i = 1;
                    ps.setString(i++, p.getProdName());
                    ps.setDouble(i++, p.getProdPrice());
                    ps.setInt(i++, p.getProdStock());
                    ps.setString(i++, p.getProdSize());
                    ps.setString(i++, p.getProdDescription());
                    ps.setString(i++, p.getProdColour());
                    if (newImage != null) {
                        ps.setBinaryStream(i++, new ByteArrayInputStream(newImage), newImage.length);
                    }
                    ps.setString(i, p.getProdID());
                    ps.executeUpdate();
                }

                if (p instanceof Fresh) {
                    int n;
                    try (PreparedStatement ps = con.prepareStatement(
                            "UPDATE fresh SET Fresh_type = ? WHERE Prod_ID = ?")) {
                        ps.setString(1, ((Fresh) p).getFreshType());
                        ps.setString(2, p.getProdID());
                        n = ps.executeUpdate();
                    }
                    if (n == 0) {   // child row missing: create it
                        try (PreparedStatement ps = con.prepareStatement(
                                "INSERT INTO fresh (Prod_ID, Fresh_type) VALUES (?, ?)")) {
                            ps.setString(1, p.getProdID());
                            ps.setString(2, ((Fresh) p).getFreshType());
                            ps.executeUpdate();
                        }
                    }
                } else if (p instanceof Artificial) {
                    int n;
                    try (PreparedStatement ps = con.prepareStatement(
                            "UPDATE artificial SET ART_material = ? WHERE Prod_ID = ?")) {
                        ps.setString(1, ((Artificial) p).getArtMaterial());
                        ps.setString(2, p.getProdID());
                        n = ps.executeUpdate();
                    }
                    if (n == 0) {
                        try (PreparedStatement ps = con.prepareStatement(
                                "INSERT INTO artificial (Prod_ID, ART_material) VALUES (?, ?)")) {
                            ps.setString(1, p.getProdID());
                            ps.setString(2, ((Artificial) p).getArtMaterial());
                            ps.executeUpdate();
                        }
                    }
                }

                con.commit();

            } catch (SQLException e) {
                con.rollback();
                throw e;
            }
        }
    }

    // Add units to the stock. Returns false if the product does not exist.
    public boolean restock(String prodID, int qty) throws SQLException {

        String sql = "UPDATE product SET Prod_Stock = Prod_Stock + ? WHERE Prod_ID = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setInt(1, qty);
            ps.setString(2, prodID);
            return ps.executeUpdate() > 0;
        }
    }

    // Sell the product again. The database trigger then sets the status from the stock.
    public boolean reactivate(String prodID) throws SQLException {

        String sql = "UPDATE product SET Prod_Status = 'In Stock' WHERE Prod_ID = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, prodID);
            return ps.executeUpdate() > 0;
        }
    }

    // The product stays in the database so order history is kept. Returns false if it does not exist.
    public boolean discontinue(String prodID) throws SQLException {

        String sql = "UPDATE product SET Prod_Status = 'Discontinued' WHERE Prod_ID = ?";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, prodID);
            return ps.executeUpdate() > 0;
        }
    }
}
