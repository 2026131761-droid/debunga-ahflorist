package servlet;

import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;
import java.util.List;

import dao.ProductMgmtDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import model.Artificial;
import model.Fresh;
import model.Product;
import util.ImageUploader;

@WebServlet("/ProductMgmtServlet")
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 5 * 1024 * 1024, maxRequestSize = 6 * 1024 * 1024)
public class ProductMgmtServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;
    private static final int PAGE_SIZE = 10;

    private final ProductMgmtDAO dao = new ProductMgmtDAO();

    private boolean isStaff(HttpSession session) {
        return session != null && "staff".equals(session.getAttribute("userRole"));
    }

    // Change "subRole" to the session attribute your login servlet uses for admin / staff
    private boolean isAdmin(HttpSession session) {
        return "admin".equals(session.getAttribute("subRole"));
    }

    private String cleanQuery(String q) {
        if (q == null) return "";
        q = q.trim();
        return q.length() > 50 ? q.substring(0, 50) : q;
    }

    private String cleanType(String t) {
        return ("fresh".equals(t) || "artificial".equals(t)) ? t : "all";
    }

    private int parsePage(String s) {
        try {
            return Math.max(1, Integer.parseInt(s));
        } catch (NumberFormatException e) {
            return 1;
        }
    }

    private String backUrl(String type, String q, int page) {
        return "ProductMgmtServlet?type=" + type
             + "&q=" + URLEncoder.encode(q, StandardCharsets.UTF_8) + "&page=" + page;
    }

    private String trim(String s) {
        return (s == null) ? "" : s.trim();
    }

    private String nullIfEmpty(String s) {
        return (s == null || s.trim().isEmpty()) ? null : s.trim();
    }

    // ---------------------------------------------------------------- list

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (!isStaff(session)) {
            response.sendRedirect("staff_login.jsp");
            return;
        }

        String type = cleanType(request.getParameter("type"));
        String q = cleanQuery(request.getParameter("q"));
        int page = parsePage(request.getParameter("page"));

        try {
            int total = dao.count(type, q);
            int pages = Math.max(1, (int) Math.ceil(total / (double) PAGE_SIZE));
            if (page > pages) page = pages;

            List<Product> rows = dao.list(type, q, (page - 1) * PAGE_SIZE, PAGE_SIZE);

            request.setAttribute("rows", rows);
            request.setAttribute("type", type);
            request.setAttribute("q", q);
            request.setAttribute("page", page);
            request.setAttribute("pages", pages);
            request.setAttribute("total", total);
            request.setAttribute("pageSize", PAGE_SIZE);

            // Search box in the shared topbar (keeps the current tab)
            request.setAttribute("searchAction", "ProductMgmtServlet");
            request.setAttribute("searchValue", q);
            request.setAttribute("searchExtraName", "type");
            request.setAttribute("searchExtraValue", type);

            request.getRequestDispatcher("staff_products.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            throw new ServletException("Could not load products: " + e.getMessage(), e);
        }
    }

    // ---------------------------------------------------------------- add / edit / restock

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession(false);
        if (!isStaff(session)) {
            response.sendRedirect("staff_login.jsp");
            return;
        }

        try {
            String type = cleanType(request.getParameter("type"));
            String q = cleanQuery(request.getParameter("q"));
            int page = parsePage(request.getParameter("page"));
            String act = trim(request.getParameter("act"));

            try {
                switch (act) {
                    case "add":     handleAdd(request, session);     break;
                    case "edit":    handleEdit(request, session);    break;
                    case "restock": handleRestock(request, session); break;
                    default: throw new IllegalArgumentException("Unknown action.");
                }
            } catch (IllegalArgumentException e) {
                session.setAttribute("flashErr", e.getMessage());
            } catch (SQLException e) {
                e.printStackTrace();
                session.setAttribute("flashErr", "Database error: " + e.getMessage());
            }

            response.sendRedirect(backUrl(type, q, page));

        } catch (IllegalStateException e) {
            // Upload larger than the limit in @MultipartConfig
            session.setAttribute("flashErr", "The upload is too large. Images must be 5 MB or smaller.");
            response.sendRedirect("ProductMgmtServlet");
        }
    }

    private void handleAdd(HttpServletRequest request, HttpSession session)
            throws SQLException, IOException, ServletException {

        String category = trim(request.getParameter("category"));
        if (!"Fresh".equals(category) && !"Artificial".equals(category)) {
            throw new IllegalArgumentException("Please choose a category.");
        }

        Product p = readProduct(request, category);
        byte[] image = ImageUploader.read(request.getPart("image"));

        String id = dao.insert(p, image);
        session.setAttribute("flashOk", "Product " + id + " added.");
    }

    private void handleEdit(HttpServletRequest request, HttpSession session)
            throws SQLException, IOException, ServletException {

        String id = trim(request.getParameter("prodID"));
        Product existing = dao.find(id);
        if (existing == null) {
            throw new IllegalArgumentException("Product not found.");
        }

        Product p = readProduct(request, existing.getProdCategory());
        p.setProdID(id);

        byte[] newImage = ImageUploader.read(request.getPart("image"));   // null keeps the current picture

        dao.update(p, newImage);

        // Only an admin can change the status
        String status = trim(request.getParameter("prodStatus"));
        if (isAdmin(session)) {
            boolean wasDiscontinued = "Discontinued".equals(existing.getProdStatus());
            if ("Discontinued".equals(status) && !wasDiscontinued) {
                dao.discontinue(id);
            } else if ("Active".equals(status) && wasDiscontinued) {
                dao.reactivate(id);
            }
        }
        session.setAttribute("flashOk", "Product " + id + " updated.");
    }

    private void handleRestock(HttpServletRequest request, HttpSession session) throws SQLException {

        String id = trim(request.getParameter("prodID"));
        int qty;
        try {
            qty = Integer.parseInt(trim(request.getParameter("qty")));
        } catch (NumberFormatException e) {
            qty = 0;
        }
        if (qty < 1 || qty > 100000) {
            throw new IllegalArgumentException("Restock quantity must be between 1 and 100000.");
        }
        if (!dao.restock(id, qty)) {
            throw new IllegalArgumentException("Product not found.");
        }
        session.setAttribute("flashOk", "Added " + qty + " unit(s) to " + id + ".");
    }

    // Read and validate the form fields shared by add and edit
    private Product readProduct(HttpServletRequest request, String category) {

        String name = trim(request.getParameter("name"));
        if (name.isEmpty() || name.length() > 100) {
            throw new IllegalArgumentException("Name is required (maximum 100 characters).");
        }

        String priceStr = trim(request.getParameter("price"));
        if (!priceStr.matches("\\d{1,8}(\\.\\d{1,2})?")) {
            throw new IllegalArgumentException("Price must be a number with up to 2 decimals.");
        }

        String stockStr = trim(request.getParameter("stock"));
        if (!stockStr.matches("\\d{1,6}")) {
            throw new IllegalArgumentException("Stock must be a whole number of 0 or more.");
        }

        String size = trim(request.getParameter("size"));
        if (size.length() > 20) {
            throw new IllegalArgumentException("Size is too long (maximum 20 characters).");
        }

        String colour = trim(request.getParameter("colour"));
        if (colour.length() > 30) {
            throw new IllegalArgumentException("Colour is too long (maximum 30 characters).");
        }

        String desc = trim(request.getParameter("description"));
        if (desc.length() > 255) {
            throw new IllegalArgumentException("Description is too long (maximum 255 characters).");
        }

        Product p;
        if ("Fresh".equals(category)) {
            String ftype = trim(request.getParameter("freshType"));
            if (ftype.length() > 50) {
                throw new IllegalArgumentException("Flower type is too long (maximum 50 characters).");
            }
            Fresh f = new Fresh();
            f.setFreshType(nullIfEmpty(ftype));
            p = f;
        } else {
            String material = trim(request.getParameter("artMaterial"));
            if (material.length() > 50) {
                throw new IllegalArgumentException("Material is too long (maximum 50 characters).");
            }
            Artificial a = new Artificial();
            a.setArtMaterial(nullIfEmpty(material));
            p = a;
        }

        p.setProdName(name);
        p.setProdCategory(category);
        p.setProdPrice(Double.parseDouble(priceStr));
        p.setProdStock(Integer.parseInt(stockStr));
        p.setProdSize(nullIfEmpty(size));
        p.setProdColour(nullIfEmpty(colour));
        p.setProdDescription(nullIfEmpty(desc));
        return p;
    }
}