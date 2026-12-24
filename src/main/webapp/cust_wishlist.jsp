<%@ page contentType="text/html; charset=UTF-8" import="java.util.List, java.util.Map,model.Product" %>
<%!
    private String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;")
                .replace(">", "&gt;").replace("\"", "&quot;");
    }

    private String price(double p) {
        return (p == Math.floor(p)) ? String.format("%.0f", p) : String.format("%.2f", p);
    }

    private String stars(double avg) {
        int n = (int) Math.round(avg);
        StringBuilder sb = new StringBuilder();
        for (int i = 1; i <= 5; i++) sb.append(i <= n ? "\u2605" : "\u2606");
        return sb.toString();
    }
%>
<%
    response.setHeader("Cache-Control", "no-store, no-cache, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);

    if (!"customer".equals(session.getAttribute("userRole"))) {
        response.sendRedirect("cust_login.jsp");
        return;
    }

    @SuppressWarnings("unchecked")
    List<Product> products = (List<Product>) request.getAttribute("products");
    @SuppressWarnings("unchecked")
    Map<String, double[]> summaries = (Map<String, double[]>) request.getAttribute("summaries");
    if (products == null || summaries == null) {      // dibuka terus tanpa lalu WishlistServlet
        response.sendRedirect("WishlistServlet");
        return;
    }

    String activePage = "wishlist";       // used by the header
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>My Wishlist - AH Florist</title>
    <link rel="stylesheet" href="css/cust.css">
    <style>
        .main-title { font-size: 20px; font-weight: 500; color: #5e4636; margin: 0 0 4px; }
        .sub { font-size: 13px; color: #7a6055; margin: 0 0 24px; }

        .grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 22px; }
        .card { position: relative; background: #fff; box-shadow: 0 2px 8px rgba(0,0,0,.15); }
        .cardlink { display: block; color: inherit; text-decoration: none; }
        .photo { width: 100%; aspect-ratio: 3 / 4; background: #e4e4e4; overflow: hidden; position: relative; }
        .photo img { width: 100%; height: 100%; object-fit: cover; display: block; }
        .soldout { position: absolute; top: 10px; left: 10px; background: rgba(0,0,0,.65); color: #fff;
                   font-size: 10px; padding: 4px 10px; border-radius: 12px; letter-spacing: .5px; }
        .info { padding: 10px 14px 14px; }
        .price { font-size: 16px; font-weight: 500; }
        .name  { font-size: 13px; color: #666; margin-top: 2px; padding-right: 26px; }
        .rate  { font-size: 12px; color: #f5a623; margin-top: 6px; }
        .rate span { color: #999; margin-left: 3px; }

        .heartform { position: absolute; right: 12px; bottom: 12px; margin: 0; }
        .heart { background: none; border: none; cursor: pointer; padding: 0; line-height: 0; }
        .heart svg { width: 20px; height: 20px; fill: #e02020; stroke: #e02020; stroke-width: 1.6; }

        .empty { color: #7a6055; font-size: 14px; padding: 40px 0; }
        .empty a { color: #5e4636; }

        @media (max-width: 1000px) { .grid { grid-template-columns: repeat(3, 1fr); } }
        @media (max-width: 700px)  { .grid { grid-template-columns: repeat(2, 1fr); gap: 14px; } }
    </style>
</head>
<body class="cust">

<%@ include file="/WEB-INF/jspf/cust_header.jspf" %>

    <div class="cust-main">
        <h1 class="main-title">My Wishlist</h1>
        <p class="sub">Saved your favourite bouquet for later!</p>

        <% if (products.isEmpty()) { %>
            <div class="empty">Your wishlist is empty. <a href="ShopServlet">Go to shop</a> and tap the heart on the bouquets you like.</div>
        <% } %>

        <div class="grid">
            <% for (Product p : products) {
                   boolean soldOut = p.getProdStock() <= 0 || "Out of Stock".equals(p.getProdStatus());
                   String img = p.getProdImage();
                   double[] s = summaries.get(p.getProdID());
                   double avg = (s == null) ? 0 : s[0];
                   int count = (s == null) ? 0 : (int) s[1]; %>
                <div class="card">
                    <a class="cardlink" href="ProdViewServlet?id=<%= esc(p.getProdID()) %>">
                        <div class="photo">
                            <% if (img != null && !img.trim().isEmpty()) { %>
                                <img src="images/products/<%= esc(img) %>" alt="<%= esc(p.getProdName()) %>">
                            <% } %>
                            <% if (soldOut) { %><span class="soldout">OUT OF STOCK</span><% } %>
                        </div>
                        <div class="info">
                            <div class="price">RM <%= price(p.getProdPrice()) %></div>
                            <div class="name"><%= esc(p.getProdName()) %></div>
                            <div class="rate">
                                <% if (count > 0) { %>
                                    <%= stars(avg) %> <span>(<%= count %>)</span>
                                <% } else { %>
                                    <span style="margin-left:0">No reviews yet</span>
                                <% } %>
                            </div>
                        </div>
                    </a>

                    <!-- Hati merah: tekan untuk buang dari wishlist -->
                    <form class="heartform" action="WishlistServlet" method="post">
                        <input type="hidden" name="prodID" value="<%= esc(p.getProdID()) %>">
                        <input type="hidden" name="from" value="wishlist">
                        <button class="heart" type="submit" title="Remove from wishlist">
                            <svg viewBox="0 0 24 24"><path d="M12 21s-7-4.6-9.5-9A5.5 5.5 0 0 1 12 6a5.5 5.5 0 0 1 9.5 6c-2.5 4.4-9.5 9-9.5 9z"/></svg>
                        </button>
                    </form>
                </div>
            <% } %>
        </div>
    </div>
    <script src="js/logout.js"></script>
</body>
</html>