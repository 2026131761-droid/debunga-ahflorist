<%@ page contentType="text/html; charset=UTF-8" import="java.util.List, java.util.Collection, model.Product" %>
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

    Object wishedObj = request.getAttribute("wishedIDs");
    Collection<?> wishedIDs = (wishedObj instanceof Collection) ? (Collection<?>) wishedObj : null;

    Object bestObj = request.getAttribute("bestSellerIDs");
    Collection<?> bestSellerIDs = (bestObj instanceof Collection) ? (Collection<?>) bestObj : null;

    Object newObj = request.getAttribute("newProductIDs");
    Collection<?> newProductIDs = (newObj instanceof Collection) ? (Collection<?>) newObj : null;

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
        /* ===== BANNER SLIDESHOW ===== */
        .banner-slider {
            position: relative;
            width: 100%;
            margin: 0 0 26px;
            border-radius: 14px;
            overflow: hidden;
            box-shadow: 0 3px 12px rgba(0, 0, 0, 0.12);
            background: #536040;
        }
        .banner-track {
            display: flex;
            transition: transform 0.6s ease-in-out;
        }
        .banner-slide {
            min-width: 100%;
            display: block;
        }
        .banner-slide img {
            width: 100%;
            height: auto;
            display: block;
        }
        .banner-dots {
            position: absolute;
            bottom: 10px;
            left: 50%;
            transform: translateX(-50%);
            display: flex;
            gap: 8px;
            z-index: 2;
        }
        .banner-dot {
            width: 9px;
            height: 9px;
            border-radius: 50%;
            border: none;
            padding: 0;
            background: rgba(255, 255, 255, 0.5);
            cursor: pointer;
            transition: all 0.25s ease;
        }
        .banner-dot.active {
            background: #fff;
            width: 22px;
            border-radius: 999px;
        }

        /* ===== BARIS SORT, FILTER & SEARCH ===== */
        .toolbar {
            display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center;
            gap: 14px 24px; margin: 0 0 32px;
        }
        .filter-left {
            display: flex; flex-wrap: wrap; align-items: center; gap: 10px;
        }

        /* Dropdown Sort by */
        .sort-select {
            appearance: none; -webkit-appearance: none;
            background: #fff url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='12' height='12' viewBox='0 0 24 24' fill='none' stroke='%234a4f2a' stroke-width='2.5'%3E%3Cpath d='M6 9l6 6 6-6'/%3E%3C/svg%3E") no-repeat right 14px center;
            border: 1.5px solid #4a4f2a; border-radius: 30px;
            padding: 9px 36px 9px 18px; font: inherit; font-size: 12px; color: #333;
            cursor: pointer; outline: none; transition: box-shadow .2s;
        }
        .sort-select:focus { box-shadow: 0 0 0 3px rgba(74,79,42,.15); }

        /* Butang Filter: All, Fresh, Artificial */
        .pill {
            padding: 9px 28px; border-radius: 30px;
            background: #fff; color: #4a4f2a; border: 1.5px solid #4a4f2a;
            font-size: 12px; font-weight: 600; letter-spacing: .5px;
            text-decoration: none; text-transform: uppercase;
            transition: all .25s ease;
        }
        .pill:hover { background: #f4f5ed; }
        .pill.active {
            background: linear-gradient(135deg, #8b8f5e 0%, #464a28 100%);
            color: #fff; border-color: transparent;
            box-shadow: 0 3px 8px rgba(0,0,0,.18);
        }

        /* Search Bar: hover & focus-within */
        .searchbox {
            position: relative;
            width: 100%;
            max-width: 280px;
            margin-left: auto;
            border-radius: 30px;
            transition: transform .2s ease, box-shadow .2s ease;
        }
        .searchbox:hover {
            transform: translateY(-1px);
            box-shadow: 0 4px 12px rgba(74, 79, 42, .14);
        }
        .searchbox:focus-within {
            transform: translateY(-1px);
            box-shadow: 0 0 0 3px rgba(74, 79, 42, .2);
        }
        .searchbox svg {
            position: absolute; left: 16px; top: 50%; transform: translateY(-50%);
            width: 14px; height: 14px; fill: none; stroke: #6b4c4c; stroke-width: 2.2;
            stroke-linecap: round; pointer-events: none;
            transition: stroke .2s ease;
        }
        .searchbox:focus-within svg {
            stroke: #4a4f2a;
        }
        .search {
            display: block; width: 100%; height: 38px; box-sizing: border-box; margin: 0;
            padding: 0 18px 0 38px; font: inherit; font-size: 12px; letter-spacing: .4px;
            color: #333; background: #fff;
            border: 1px solid #d5d5d5; border-radius: 30px; outline: none;
            transition: border-color .2s ease, background .2s ease;
        }
        .search:hover {
            border-color: #8b8f5e;
        }
        .search:focus {
            border-color: #4a4f2a;
        }

        /* ===== GRID & KAD PRODUK ===== */
        .grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 22px; }
        .card {
            background: #fff;
            box-shadow: 0 3px 12px rgba(0, 0, 0, .12);
            position: relative;
            overflow: hidden;
            display: flex;
            flex-direction: column;
            transition: transform .3s, box-shadow .3s;
        }

        /* naik sikit bila cursor kena */
        .card:hover {
            transform: translateY(-6px);
            box-shadow: 0 12px 24px rgba(80, 40, 50, .2);
        }

        /* fade in dan naik masa scroll */
        @supports (animation-timeline: view()) {
            .card {
                animation: card-up linear both;
                animation-timeline: view();
                animation-range: entry 0% entry 60%;
            }
        }

        @keyframes card-up {
            from { opacity: 0; translate: 0 60px; }
        }

        .cardlink { display: flex; flex-direction: column; height: 100%; color: inherit; text-decoration: none; }
        .photo { width: 100%; aspect-ratio: 3 / 4; background: #e4e4e4; overflow: hidden; position: relative; }
        .photo img { width: 100%; height: 100%; object-fit: cover; display: block; }

        /* Label Atas Gambar */
        .badge {
            position: absolute; top: 12px; left: 12px; z-index: 2;
            padding: 5px 12px; border-radius: 999px;
            font-size: 10px; font-weight: 700; letter-spacing: .6px;
            text-transform: uppercase; color: #fff;
        }
        .badge.bestseller { background: #5b2632; }
        .badge.new        { background: #5d5f36; }
        .badge.soldout    { background: rgba(0,0,0,.68); }

        /* Bahagian Bawah Kad (Gradient Olive) */
        .info {
            flex: 1; padding: 14px 16px 16px;
            background: linear-gradient(180deg, #757749 0%, #3d3e21 100%);
            color: #fff;
        }
        .info .price { font-size: 16px; font-weight: 700; }
        .info .name  { font-size: 13px; color: #f6f6f2; margin-top: 3px; padding-right: 28px; font-weight: 500; }
        .info .meta  { font-size: 11px; color: rgba(255,255,255,.82); margin-top: 4px; }
        .empty { text-align: center; color: #7a6055; padding: 60px 0; font-size: 15px; grid-column: 1 / -1; }

        /* Butang love */
        .wishform { position: absolute; right: 14px; bottom: 14px; margin: 0; z-index: 2; }
        .heart { background: none; border: none; cursor: pointer; padding: 0; }
        .heart svg { width: 22px; height: 22px; stroke: #fff; stroke-width: 1.7; fill: none; }
        .heart:hover svg { stroke: #ffd1d1; }
        .heart.on svg { fill: #ff4d4d; stroke: #ff4d4d; }
        .heart:disabled { opacity: .5; cursor: wait; }

        /* Tab & Mobile */
        @media (max-width: 1000px) { .grid { grid-template-columns: repeat(3, 1fr); } }
        @media (max-width: 700px) {
            .grid { grid-template-columns: repeat(2, 1fr); gap: 14px; }
            .pill { padding: 8px 20px; }
            .info { padding: 12px 12px 14px; }
            .filter-left { justify-content: center; width: 100%; }
            .searchbox { max-width: none; }
        }
    </style>
</head>
<body class="cust">

<%@ include file="/WEB-INF/jspf/cust_header.jspf" %>

    <div class="cust-main">
        <!-- BANNER SLIDESHOW -->
        <div class="banner-slider" id="bannerSlider">
            <div class="banner-track" id="bannerTrack">
                <div class="banner-slide">
                    <img src="images/banner1.png" alt="Banner 1">
                </div>
                <div class="banner-slide">
                    <img src="images/banner2.png" alt="Banner 2">
                </div>
            </div>
            <div class="banner-dots" id="bannerDots"></div>
        </div>

        <!-- TOOLBAR: SORT, FILTER & SEARCH -->
        <div class="toolbar">
            <div class="filter-left">
                <select class="sort-select" id="sortSelect" aria-label="Sort products">
                    <option value="default">Sort by</option>
                    <option value="price_asc">Price: Low to High</option>
                    <option value="price_desc">Price: High to Low</option>
                    <option value="popular">Most Popular</option>
                </select>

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

        <!-- GRID PRODUK -->
        <div class="grid" id="prodGrid">
            <% if (products.isEmpty()) { %>
                <div class="empty">NO BOUQUET YET</div>
            <% } %>

            <% int idx = 0;
               for (Product p : products) {
                   boolean soldOut = p.getProdStock() <= 0 || "Out of Stock".equals(p.getProdStatus());
                   String img = p.getProdImage();
                   boolean wished = wishedIDs != null && wishedIDs.contains(p.getProdID());
                   boolean isBestSeller = bestSellerIDs != null && bestSellerIDs.contains(p.getProdID());
                   boolean isNew = newProductIDs != null && newProductIDs.contains(p.getProdID());
            %>
                <div class="card" data-index="<%= idx %>" data-price="<%= p.getProdPrice() %>" data-wished="<%= wished ? 1 : 0 %>">
                    <a class="cardlink" href="ProdViewServlet?id=<%= esc(p.getProdID()) %>">
                        <div class="photo">
                            <% if (img != null && !img.trim().isEmpty()) { %>
                                <img src="images/products/<%= esc(img) %>" alt="<%= esc(p.getProdName()) %>">
                            <% } %>
                            <% if (soldOut) { %>
                                <span class="badge soldout">OUT OF STOCK</span>
                            <% } else if (isBestSeller) { %>
                                <span class="badge bestseller">BEST SELLER</span>
                            <% } else if (isNew) { %>
                                <span class="badge new">NEW</span>
                            <% } %>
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
            <%     idx++;
               } %>

            <div class="empty" id="noMatch" style="display: none;">No product matches your search.</div>
        </div>
    </div>

    <script>
        // 1. Love guna AJAX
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

        // 2. Search ikut nama produk
        var grid = document.getElementById('prodGrid');
        var search = document.getElementById('search');
        var sortSelect = document.getElementById('sortSelect');
        var noMatch = document.getElementById('noMatch');

        function getCards() {
            return Array.prototype.slice.call(grid.querySelectorAll('.card'));
        }

        function filterCards() {
            var q = search.value.trim().toLowerCase();
            var cards = getCards();
            var found = 0;
            cards.forEach(function (card) {
                var match = card.querySelector('.name').textContent.toLowerCase().indexOf(q) !== -1;
                card.style.display = match ? '' : 'none';
                if (match) found++;
            });
            noMatch.style.display = (cards.length > 0 && found === 0) ? '' : 'none';
        }

        // 3. Sort produk
        function sortCards() {
            var mode = sortSelect.value;
            var cards = getCards();
            cards.sort(function (a, b) {
                if (mode === 'price_asc') {
                    return parseFloat(a.dataset.price) - parseFloat(b.dataset.price);
                } else if (mode === 'price_desc') {
                    return parseFloat(b.dataset.price) - parseFloat(a.dataset.price);
                } else if (mode === 'popular') {
                    return parseInt(b.dataset.wished, 10) - parseInt(a.dataset.wished, 10);
                }
                return parseInt(a.dataset.index, 10) - parseInt(b.dataset.index, 10);
            });
            cards.forEach(function (c) {
                grid.insertBefore(c, noMatch);
            });
        }

        search.addEventListener('input', filterCards);
        sortSelect.addEventListener('change', sortCards);
        filterCards();

        // 4. Banner Slideshow automatik (bertukar setiap 4 saat)
        (function () {
            var track = document.getElementById('bannerTrack');
            var dotsWrap = document.getElementById('bannerDots');
            if (!track || !dotsWrap) return;

            var slides = track.querySelectorAll('.banner-slide');
            var total = slides.length;
            var current = 0;
            var timer;

            slides.forEach(function (_, i) {
                var dot = document.createElement('button');
                dot.type = 'button';
                dot.className = 'banner-dot' + (i === 0 ? ' active' : '');
                dot.setAttribute('aria-label', 'Slide ' + (i + 1));
                dot.addEventListener('click', function () {
                    goToSlide(i);
                    resetTimer();
                });
                dotsWrap.appendChild(dot);
            });

            var dots = dotsWrap.querySelectorAll('.banner-dot');

            function goToSlide(index) {
                current = (index + total) % total;
                track.style.transform = 'translateX(-' + (current * 100) + '%)';
                dots.forEach(function (d, i) {
                    d.classList.toggle('active', i === current);
                });
            }

            function resetTimer() {
                clearInterval(timer);
                timer = setInterval(function () {
                    goToSlide(current + 1);
                }, 4000);
            }

            if (total > 1) resetTimer();
        })();
    </script>

    <script src="js/logout.js"></script>
</body>
</html>