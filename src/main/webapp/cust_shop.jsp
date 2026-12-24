<%@ page contentType="text/html; charset=UTF-8" import="java.util.List, java.util.Collection,model.Product" %>
<%!
    private String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;")
                .replace(">", "&gt;").replace("\"", "&quot;");
    }

    private String price(double p) {
        return (p == Math.floor(p)) ? String.format("%.0f", p) : String.format("%.2f", p);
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
    if (products == null) {              // dibuka terus tanpa lalu ShopServlet
        response.sendRedirect("ShopServlet");
        return;
    }
    String type = (String) request.getAttribute("type");
    if (type == null) type = "all";

    // Optional: kalau ShopServlet hantar senarai prodID wishlist (attribute "wishedIDs"),
    // love akan jadi merah. Kalau tiada, love kekal kosong (tak error).
    Object wishedObj = request.getAttribute("wishedIDs");
    Collection<?> wishedIDs = (wishedObj instanceof Collection) ? (Collection<?>) wishedObj : null;

    String activePage = "shop";          // used by the header
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Shop - AH Florist</title>
    <link rel="stylesheet" href="css/cust.css">
    <style>
        .toolbar {
            display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center;
            gap: 16px 40px; margin: 0 0 32px;
        }
        .searchbox { position: relative; width: 100%; max-width: 300px; margin-left: auto; }
        .searchbox svg {
            position: absolute; left: 18px; top: 50%; transform: translateY(-50%);
            width: 14px; height: 14px; fill: none; stroke: #8a6a5a; stroke-width: 2.2;
            stroke-linecap: round; pointer-events: none;
        }
        .search {
            display: block; width: 100%; height: 36px; box-sizing: border-box; margin: 0;
            padding: 0 20px 0 40px; font: inherit; font-size: 12px; letter-spacing: .5px;
            color: #8a6a5a; background: rgba(255,255,255,.7);
            border: 1px solid #ddd; border-radius: 30px; outline: none;
            transition: background .2s, border-color .2s, box-shadow .2s;
        }
        .search:hover { background: #fdf0f2; border-color: #e8a9b4; cursor: pointer; }
        .search:focus {
            background: #fff; border-color: #916F54; cursor: text;
            box-shadow: 0 0 0 3px rgba(145,111,84,.2);
        }

        .filters { display: flex; flex-wrap: wrap; gap: 14px; margin: 0; }
        .pill {
            padding: 10px 36px; border-radius: 30px; background: rgba(255,255,255,.7); color: #8a6a5a;
            font-size: 12px; letter-spacing: .5px; text-decoration: none; text-transform: uppercase;
        }
        .pill.active {
            background: linear-gradient(135deg, #EE8F8F, #916F54); color: #fff;
            box-shadow: 0 3px 8px rgba(0,0,0,.25);
        }

        .grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 22px; }
        .card { background: #fff; box-shadow: 0 2px 8px rgba(0,0,0,.15); position: relative; }
        .cardlink { display: block; color: inherit; text-decoration: none; }
        .photo { width: 100%; aspect-ratio: 3 / 4; background: #e4e4e4; overflow: hidden; position: relative; }
        .photo img { width: 100%; height: 100%; object-fit: cover; display: block; }
        .soldout {
            position: absolute; top: 10px; left: 10px; background: rgba(0,0,0,.65);
            color: #fff; font-size: 10px; padding: 4px 10px; border-radius: 12px; letter-spacing: .5px;
        }
        .info { padding: 12px 14px 16px; }
        .info .price { font-size: 16px; font-weight: 500; }
        .info .name  { font-size: 13px; color: #666; margin-top: 2px; padding-right: 26px; }
        .info .meta  { font-size: 12px; color: #999; margin-top: 6px; }
        .empty { text-align: center; color: #7a6055; padding: 60px 0; font-size: 15px; grid-column: 1 / -1; }

        /* Butang love */
        .wishform { position: absolute; right: 12px; bottom: 12px; margin: 0; z-index: 2; }
        .heart { background: none; border: none; cursor: pointer; padding: 0; }
        .heart svg { width: 22px; height: 22px; stroke: #3d3d2f; stroke-width: 1.6; fill: none; }
        .heart:hover svg { stroke: #e02020; }
        .heart.on svg { fill: #e02020; stroke: #e02020; }
        .heart:disabled { opacity: .5; cursor: wait; }   /* TAMBAH: masa tunggu respons */

        /* Tab */
        @media (max-width: 1000px) { .grid { grid-template-columns: repeat(3, 1fr); } }
        /* Mobile */
        @media (max-width: 700px) {
            .grid { grid-template-columns: repeat(2, 1fr); gap: 14px; }
            .pill { padding: 9px 22px; }
            .info { padding: 10px 10px 14px; }
            .filters { justify-content: center; width: 100%; }
            .searchbox { max-width: none; }
        }
    </style>
</head>
<body class="cust">

<%@ include file="/WEB-INF/jspf/cust_header.jspf" %>

    <div class="cust-main">

        <div class="toolbar">
            <div class="filters">
                <a class="pill <%= "all".equals(type)        ? "active" : "" %>" href="ShopServlet?type=all">All</a>
                <a class="pill <%= "fresh".equals(type)      ? "active" : "" %>" href="ShopServlet?type=fresh">Fresh</a>
                <a class="pill <%= "artificial".equals(type) ? "active" : "" %>" href="ShopServlet?type=artificial">Artificial</a>
            </div>

            <div class="searchbox">
                <svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5 21 21"/></svg>
                <input type="search" class="search" id="search" placeholder="Search"
                       aria-label="Search product name" autocomplete="off"
                       onfocus="this.placeholder='Type to search'" onblur="this.placeholder='Search'">
            </div>
        </div>

        <div class="grid">
            <% if (products.isEmpty()) { %>
                <div class="empty">NO BOUQUET YET</div>
            <% } %>

            <% for (Product p : products) {
                   boolean soldOut = p.getProdStock() <= 0 || "Out of Stock".equals(p.getProdStatus());
                   String img = p.getProdImage();
                   boolean wished = wishedIDs != null && wishedIDs.contains(p.getProdID()); %>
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
                            <div class="meta"><%= esc(p.getProdCategory()) %><%= p.getProdSize() != null ? " &middot; " + esc(p.getProdSize()) : "" %></div>
                        </div>
                    </a>

                    <form class="wishform" action="WishlistServlet" method="post">
                        <input type="hidden" name="prodID" value="<%= esc(p.getProdID()) %>">
                        <button class="heart <%= wished ? "on" : "" %>" type="submit" title="Wishlist">
                            <svg viewBox="0 0 24 24"><path d="M12 21s-7-4.6-9.5-9A5.5 5.5 0 0 1 12 6a5.5 5.5 0 0 1 9.5 6c-2.5 4.4-9.5 9-9.5 9z"/></svg>
                        </button>
                    </form>
                </div>
            <% } %>

            <div class="empty" id="noMatch" style="display: none;">No product matches your search.</div>
        </div>
    </div>

    <!-- TAMBAH: love guna AJAX, halaman tak reload dan kekal kat shop -->
    <script>
        document.querySelectorAll('form.wishform').forEach(function (f) {
            f.addEventListener('submit', function (e) {
                e.preventDefault();
                var btn = f.querySelector('.heart');
                if (btn.disabled) return;
                btn.disabled = true;

                var body = new URLSearchParams();
                body.append('prodID', f.querySelector('input[name=prodID]').value);
                body.append('ajax', '1');

                fetch('WishlistServlet', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
                    body: body.toString()
                })
                .then(function (r) {
                    if (r.status === 401) { window.location.href = 'cust_login.jsp'; return null; }
                    return r.text();
                })
                .then(function (t) {
                    if (t === null) return;
                    if (t.trim() === 'OK') {
                        btn.classList.toggle('on');
                    } else {
                        alert('Could not update wishlist. Please try again.');
                    }
                    btn.disabled = false;
                })
                .catch(function () {
                    alert('Connection failed. Please try again.');
                    btn.disabled = false;
                });
            });
        });

        // Cari ikut nama produk
        var search = document.getElementById('search');
        var cards = document.querySelectorAll('.grid .card');

        function filterCards() {
            var q = search.value.trim().toLowerCase();
            var found = 0;
            cards.forEach(function (card) {
                var match = card.querySelector('.name').textContent.toLowerCase().indexOf(q) !== -1;
                card.style.display = match ? '' : 'none';
                if (match) found++;
            });
            document.getElementById('noMatch').style.display = (cards.length > 0 && found === 0) ? '' : 'none';
        }

        search.addEventListener('input', filterCards);
        filterCards();
    </script>

    <script src="js/logout.js"></script>
</body>
</html>