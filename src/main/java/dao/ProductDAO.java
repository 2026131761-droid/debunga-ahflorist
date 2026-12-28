package dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

import model.Artificial;
import model.Fresh;
import model.Product;
import util.DBConnection;

public class ProductDAO {

    // Img_Key = Prod_ID when the product has an image, otherwise NULL (the BLOB itself is not loaded here)
    private static final String SELECT_BASE =
            "SELECT p.Prod_ID, p.Prod_name, p.Prod_Category, p.Prod_Price, p.Prod_Stock, "
          + "p.Prod_size, p.Prod_Status, p.Prod_Description, p.Prod_Colour, "
          + "CASE WHEN p.Prod_Image IS NULL THEN NULL ELSE p.Prod_ID END AS Img_Key, "
          + "f.Fresh_type, a.ART_material "
          + "FROM product p "
          + "LEFT JOIN fresh f ON f.Prod_ID = p.Prod_ID "
          + "LEFT JOIN artificial a ON a.Prod_ID = p.Prod_ID ";

    // type: "all", "fresh" or "artificial". Discontinued products are hidden.
    public List<Product> findByType(String type) throws SQLException {

        String where = "WHERE p.Prod_Status <> 'Discontinued' ";
        if ("fresh".equals(type)) {
            where += "AND f.Prod_ID IS NOT NULL ";
        } else if ("artificial".equals(type)) {
            where += "AND a.Prod_ID IS NOT NULL ";
        }

        String sql = SELECT_BASE + where + "ORDER BY p.Prod_name";

        List<Product> list = new ArrayList<>();

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                list.add(mapRow(rs));
            }
        }
        return list;
    }

    // Returns null for a discontinued product
    public Product findById(String prodID) throws SQLException {

        String sql = SELECT_BASE + "WHERE p.Prod_ID = ? AND p.Prod_Status <> 'Discontinued'";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setString(1, prodID);

            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return mapRow(rs);
                }
            }
        }
        return null;
    }

    // Featured work on the homepage: newest products in stock that have an image
    public List<Product> findFeatured(int limit) throws SQLException {

        String sql = SELECT_BASE
                   + "WHERE p.Prod_Status IN ('In Stock', 'Low Stock') AND p.Prod_Image IS NOT NULL "
                   + "ORDER BY p.Prod_ID DESC "
                   + "FETCH FIRST ? ROWS ONLY";

        List<Product> list = new ArrayList<>();

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {

            ps.setInt(1, limit);

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRow(rs));
                }
            }
        }
        return list;
    }

    // ID produk NEW (top N produk terbaru yang belum Discontinued)
    public Set<String> findNewProductIDs(int limit) throws SQLException {
        Set<String> ids = new HashSet<>();
        String sql = "SELECT Prod_ID FROM product "
                   + "WHERE Prod_Status <> 'Discontinued' "
                   + "ORDER BY Prod_ID DESC "
                   + "FETCH FIRST ? ROWS ONLY";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, limit);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    ids.add(rs.getString("Prod_ID"));
                }
            }
        }
        return ids;
    }

    // ID produk BEST SELLER (top N paling banyak terjual)
    // Nota: Tukar nama table/column 'orderproduct' & 'Quantity' ikut database awak jika berbeza
    public Set<String> findBestSellerIDs(int limit) throws SQLException {
        Set<String> ids = new HashSet<>();
        String sql = "SELECT prod_id, SUM(orprod_quantity) AS total_sold "
                   + "FROM orderproduct "
                   + "GROUP BY prod_id "
                   + "ORDER BY total_sold DESC "
                   + "FETCH FIRST ? ROWS ONLY";

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, limit);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    ids.add(rs.getString("prod_id"));
                }
            }
        }
        return ids;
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
}