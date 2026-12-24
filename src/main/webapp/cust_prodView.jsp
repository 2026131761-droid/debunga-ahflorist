<%@ page contentType="text/html; charset=UTF-8"
         import="java.util.List, java.text.SimpleDateFormat, java.util.Locale,model.*" %>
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

    // "Aisha Rahman" -> "Aisha R."
    private String shortName(String full) {
        if (full == null || full.trim().isEmpty()) return "Customer";
        String[] parts = full.trim().split("\\s+");
        if (parts.length > 1) {
            return parts[0] + " " + Character.toUpperCase(parts[1].charAt(0)) + ".";
        }
        return parts[0];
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

    Product p = (Product) request.getAttribute("product");
    if (p == null) {                       // dibuka terus tanpa lalu ProdViewServlet
        response.sendRedirect("ShopServlet");
        return;
    }

    @SuppressWarnings("unchecked")
    List<Review> reviews = (List<Review>) request.getAttribute("reviews");
    double avg      = (Double) request.getAttribute("avgRating");
    int reviewCount = (Integer) request.getAttribute("reviewCount");
    boolean wished  = (Boolean) request.getAttribute("wished");
    boolean showAll = (Boolean) request.getAttribute("showAll");
    String reviewOrderID = (String) request.getAttribute("reviewOrderID");   // null = cannot review yet

    boolean soldOut = p.getProdStock() <= 0 || "Out of Stock".equals(p.getProdStatus());
    String img = p.getProdImage();
    SimpleDateFormat df = new SimpleDateFormat("d MMMM yyyy", Locale.ENGLISH);

    // Messages from redirects
    String ok = null, err = null;
    if (request.getParameter("added") != null)    ok = "Added to cart.";
    if (request.getParameter("reviewed") != null) ok = "Your review has been submitted.";
    String e = request.getParameter("err");
    if ("stock".equals(e))      err = "The quantity is more than the stock available.";
    if ("rating".equals(e))     err = "Please choose a star rating.";
    if ("text".equals(e))       err = "Your review cannot be empty or longer than 500 characters.";
    if ("notallowed".equals(e)) err = "You can only review a bouquet from a delivered order, once per purchase.";
    if ("db".equals(e))         err = "Your review could not be submitted. Please try again.";

    String activePage = "shop";            // used by the header
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title><%= esc(p.getProdName()) %> - AH Florist</title>
    <link rel="stylesheet" href="css/cust.css">
    <style>
        .box { background: #fff; border-radius: 14px; box-shadow: 0 2px 10px rgba(0,0,0,.08); padding: 36px 40px; margin-bottom: 18px; }

        .top { display: flex; gap: 40px; align-items: flex-start; }
        .photo { width: 280px; aspect-ratio: 3 / 4; background: #e4e4e4; flex-shrink: 0; box-shadow: 0 2px 8px rgba(0,0,0,.2); }
        .photo img { width: 100%; height: 100%; object-fit: cover; display: block; }
        .detail { flex: 1; min-width: 0; }
        .detail h1 { font-size: 24px; font-weight: 400; margin: 0 0 4px; }
        .price { font-size: 19px; font-weight: 600; margin-bottom: 8px; }
        .rating { font-size: 13px; color: #f5a623; margin-bottom: 12px; }
        .rating span { color: #999; margin-left: 4px; }
        .desc { font-size: 13px; line-height: 1.6; color: #555; margin-bottom: 14px; }
        .ship { font-size: 12px; color: #555; margin-bottom: 14px; }
        .qty { font-size: 12px; color: #555; display: flex; align-items: center; gap: 8px; margin-bottom: 14px; }
        .qty button { width: 22px; height: 22px; border: none; background: #7a8a5a; color: #fff; border-radius: 4px;
                      font-size: 14px; line-height: 1; cursor: pointer; padding: 0; }
        .qty input { width: 44px; text-align: center; border: none; font-size: 13px; background: transparent; }
        .actions { display: flex; align-items: center; gap: 14px; flex-wrap: wrap; }
        .actions form.cartform { display: flex; gap: 14px; }
        .btn { padding: 11px 30px; border-radius: 6px; border: 1px solid transparent; font-size: 12px; cursor: pointer; }
        .btn-cart { background: #a9b08a; color: #3d3d2f; border-color: #8f9770; }
        .btn-buy  { background: #3d3d2f; color: #fff; }
        .btn:disabled { opacity: .45; cursor: not-allowed; }
        .heart { background: none; border: none; cursor: pointer; padding: 0; }
        .heart svg { width: 24px; height: 24px; stroke: #3d3d2f; stroke-width: 1.6; fill: none; }
        .heart.on svg { fill: #e02020; stroke: #e02020; }

        .msg { padding: 10px 16px; border-radius: 10px; font-size: 13px; margin-bottom: 14px; }
        .msg.ok  { background: #e5f0dc; color: #3b5a2a; }
        .msg.err { background: #f7dcdc; color: #8a2222; }

        .box h2 { font-size: 16px; font-weight: 500; margin: 0 0 22px; }
        .spec { display: grid; grid-template-columns: 160px 1fr; row-gap: 14px; font-size: 13px; }
        .spec .k { color: #888; }

        .comments h3 { font-size: 15px; font-weight: 500; margin: 6px 0 14px; padding: 0 6px; }
        .comment { padding: 0 6px 12px; margin-bottom: 12px; border-bottom: 1px solid #f0c4cb; }
        .comment .head { display: flex; align-items: center; flex-wrap: wrap; gap: 8px; font-size: 13px; }
        .comment .stars { color: #f5a623; font-size: 13px; }
        .badge { background: #cfe3bf; color: #4a6b34; font-size: 10px; padding: 2px 9px; border-radius: 8px; }
        .comment .date { color: #999; font-size: 11px; }
        .comment p { font-size: 13px; margin: 6px 0 0; color: #444; }
        .more { font-size: 12px; color: #888; text-decoration: none; padding: 0 6px; }
        .more:hover { color: #3d3d2f; }
        .none { font-size: 13px; color: #999; padding: 0 6px 14px; }

        .writebox { background: #fff; border-radius: 14px; box-shadow: 0 2px 10px rgba(0,0,0,.08); padding: 26px 30px; margin-top: 20px; }
        .writebox h3 { font-size: 15px; font-weight: 500; margin: 0 0 12px; }
        .writebox select, .writebox textarea { width: 100%; border: 1px solid #d0d0d0; border-radius: 8px;
                                               padding: 10px 12px; font-size: 13px; font-family: inherit; margin-bottom: 10px; }
        .writebox textarea { min-height: 90px; resize: vertical; }
        .writebox .btn-buy { padding: 10px 28px; }

        /* Tab */
        @media (max-width: 900px) {
            .box { padding: 28px; }
            .top { gap: 26px; }
            .photo { width: 220px; }
        }
        /* Mobile */
        @media (max-width: 600px) {
            .box { padding: 20px 16px; }
            .top { flex-direction: column; align-items: stretch; }
            .photo { width: 100%; max-width: 280px; margin: 0 auto; }
            .detail h1 { font-size: 20px; }
            .spec { grid-template-columns: 110px 1fr; }
            .writebox { padding: 20px 16px; }
        }
    </style>
</head>
<body class="cust">

<%@ include file="/WEB-INF/jspf/cust_header.jspf" %>

    <div class="cust-main">

        <a class="back" href="ShopServlet" title="Back">&#8592;</a>

        <% if (ok != null)  { %><div class="msg ok"><%= esc(ok) %></div><% } %>
        <% if (err != null) { %><div class="msg err"><%= esc(err) %></div><% } %>

        <!-- Kad utama -->
        <div class="box">
            <div class="top">
                <div class="photo">
                    <% if (img != null && !img.trim().isEmpty()) { %>
                        <img src="images/products/<%= esc(img) %>" alt="<%= esc(p.getProdName()) %>">
                    <% } %>
                </div>

                <div class="detail">
                    <h1><%= esc(p.getProdName()) %></h1>
                    <div class="price">RM <%= price(p.getProdPrice()) %></div>

                    <div class="rating">
                        <% if (reviewCount > 0) { %>
                            <%= stars(avg) %> <span><%= String.format("%.1f", avg) %> &middot; <%= reviewCount %> review<%= reviewCount > 1 ? "s" : "" %></span>
                        <% } else { %>
                            <span style="margin-left:0">No reviews yet</span>
                        <% } %>
                    </div>

                    <div class="desc"><%= p.getProdDescription() == null || p.getProdDescription().trim().isEmpty()
                                          ? "No description." : esc(p.getProdDescription()) %></div>

                    <div class="ship">Pre-order Shipping: 7-12 days</div>

                    <div class="actions">
                        <form class="cartform" action="CartServlet" method="post">
                            <input type="hidden" name="prodID" value="<%= esc(p.getProdID()) %>">

                            <div class="qty" style="margin:0">
                                Quantity:
                                <button type="button" onclick="changeQty(-1)">&minus;</button>
                                <input type="number" id="qty" name="qty" value="1" min="1" max="<%= Math.max(p.getProdStock(), 1) %>">
                                <button type="button" onclick="changeQty(1)">+</button>
                                bouquet(s)
                            </div>
                        </form>
                    </div>

                    <div style="height:12px"></div>

                    <div class="actions">
                        <!-- Dua butang hantar ke servlet yang sama, nilai action beza -->
                        <form class="cartform" action="CartServlet" method="post" id="cartForm">
                            <input type="hidden" name="prodID" value="<%= esc(p.getProdID()) %>">
                            <input type="hidden" name="qty" id="qtyHidden" value="1">
                            <button class="btn btn-cart" type="submit" name="action" value="add" <%= soldOut ? "disabled" : "" %>>Add to Cart</button>
                            <button class="btn btn-buy"  type="submit" name="action" value="buy" <%= soldOut ? "disabled" : "" %>>Buy Now</button>
                        </form>

                        <form action="WishlistServlet" method="post">
                            <input type="hidden" name="prodID" value="<%= esc(p.getProdID()) %>">
                            <button class="heart <%= wished ? "on" : "" %>" type="submit" title="Wishlist">
                                <svg viewBox="0 0 24 24"><path d="M12 21s-7-4.6-9.5-9A5.5 5.5 0 0 1 12 6a5.5 5.5 0 0 1 9.5 6c-2.5 4.4-9.5 9-9.5 9z"/></svg>
                            </button>
                        </form>
                    </div>

                    <% if (soldOut) { %>
                        <div style="font-size:12px;color:#a33;margin-top:10px">Sorry, this bouquet is out of stock.</div>
                    <% } %>
                </div>
            </div>
        </div>

        <!-- Spesifikasi -->
        <div class="box">
            <h2>Product Specification</h2>
            <div class="spec">
                <div class="k">Product Name</div><div><%= esc(p.getProdName()) %></div>
                <div class="k">Category</div><div><%= esc(p.getProdCategory()) %> Flower Bouquet</div>
                <% if (p.getProdSize() != null && !p.getProdSize().trim().isEmpty()) { %>
                    <div class="k">Size</div><div><%= esc(p.getProdSize()) %></div>
                <% } %>
                <% if (p.getProdColour() != null && !p.getProdColour().trim().isEmpty()) { %>
                    <div class="k">Colour</div><div><%= esc(p.getProdColour()) %></div>
                <% } %>
                <% if (p instanceof Fresh) { %>
                    <div class="k">Flower Type</div><div><%= esc(((Fresh) p).getFreshType()) %></div>
                <% } else if (p instanceof Artificial) { %>
                    <div class="k">Material</div><div><%= esc(((Artificial) p).getArtMaterial()) %></div>
                <% } %>
                <div class="k">Availability</div>
                <div><%= soldOut ? "Out of Stock" : "Available (" + p.getProdStock() + " in stock)" %></div>
            </div>
        </div>

        <!-- Komen -->
        <div class="comments">
            <h3>Comments</h3>

            <% if (reviews.isEmpty()) { %>
                <div class="none">Be the first customer that drop the comment!</div>
            <% } %>

            <% for (Review r : reviews) { %>
                <div class="comment">
                    <div class="head">
                        <span class="stars"><%= stars(r.getRevRating()) %></span>
                        <span><%= esc(shortName(r.getCustName())) %></span>
                        <% if (r.isVerified()) { %><span class="badge">Verified Purchase</span><% } %>
                        <span class="date"><%= df.format(r.getRevDate()) %></span>
                    </div>
                    <p><%= esc(r.getRevText()) %></p>
                </div>
            <% } %>

            <% if (!showAll && reviewCount > 5) { %>
                <a class="more" href="ProdViewServlet?id=<%= esc(p.getProdID()) %>&all=1">View all comments &rarr;</a>
            <% } else if (showAll && reviewCount > 5) { %>
                <a class="more" href="ProdViewServlet?id=<%= esc(p.getProdID()) %>">Show fewer &uarr;</a>
            <% } %>
        </div>

        <!-- Tulis komen -->
        <div class="writebox" id="write">
            <h3>Write a review</h3>
            <% if (reviewOrderID != null) { %>
                <form action="ReviewServlet" method="post">
                    <input type="hidden" name="prodID" value="<%= esc(p.getProdID()) %>">
                    <input type="hidden" name="orderID" value="<%= esc(reviewOrderID) %>">
                    <select name="rating" required>
                        <option value="">Choose a rating</option>
                        <option value="5">&#9733;&#9733;&#9733;&#9733;&#9733; (5)</option>
                        <option value="4">&#9733;&#9733;&#9733;&#9733;&#9734; (4)</option>
                        <option value="3">&#9733;&#9733;&#9733;&#9734;&#9734; (3)</option>
                        <option value="2">&#9733;&#9733;&#9734;&#9734;&#9734; (2)</option>
                        <option value="1">&#9733;&#9734;&#9734;&#9734;&#9734; (1)</option>
                    </select>
                    <textarea name="text" maxlength="500" placeholder="Share your experience..." required></textarea>
                    <button class="btn btn-buy" type="submit">Submit</button>
                </form>
            <% } else { %>
                <p style="font-size:13px;color:#777;margin:0">
                    You can review this bouquet after your order has been delivered. Each purchase can be reviewed once.
                </p>
            <% } %>
        </div>

    </div>

    <script>
        var qtyInput = document.getElementById('qty');
        var qtyHidden = document.getElementById('qtyHidden');

        function syncQty() {
            var max = parseInt(qtyInput.max, 10) || 1;
            var v = parseInt(qtyInput.value, 10) || 1;
            if (v < 1) v = 1;
            if (v > max) v = max;
            qtyInput.value = v;
            qtyHidden.value = v;
        }
        function changeQty(delta) {
            qtyInput.value = (parseInt(qtyInput.value, 10) || 1) + delta;
            syncQty();
        }
        qtyInput.addEventListener('input', syncQty);
    </script>
    <script src="js/logout.js"></script>
</body>
</html>