<%@ page contentType="text/html; charset=UTF-8" import="java.util.List,model.CartItem,model.Product" %>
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
    List<CartItem> items = (List<CartItem>) request.getAttribute("items");
    if (items == null) {                 // dibuka terus tanpa lalu CartServlet
        response.sendRedirect("CartServlet");
        return;
    }

    String err = "stock".equals(request.getParameter("err")) ? "Quantity exceed available stock." : null;

    String activePage = "cart";          // used by the header
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Cart - AH Florist</title>
    <link rel="stylesheet" href="css/cust.css">
    <style>
        body { padding-bottom: 110px; }

        .msg { padding: 10px 16px; border-radius: 10px; font-size: 13px; margin-bottom: 14px;
               background: #f7dcdc; color: #8a2222; }

        .row { display: flex; align-items: center; gap: 14px; margin-bottom: 16px; }
        .item { flex: 1; min-width: 0; display: flex; align-items: center; gap: 18px; background: #fff; border-radius: 14px;
                box-shadow: 0 2px 8px rgba(0,0,0,.1); padding: 20px 24px; min-height: 150px; }
        .pick { width: 20px; height: 20px; accent-color: #4a4f2a; flex-shrink: 0; cursor: pointer; }
        .thumb { width: 96px; height: 128px; background: #e4e4e4; flex-shrink: 0; box-shadow: 0 2px 6px rgba(0,0,0,.2); }
        .thumb img { width: 100%; height: 100%; object-fit: cover; display: block; }
        .info { flex: 1; min-width: 0; align-self: stretch; display: flex; flex-direction: column; justify-content: space-between; }
        .name { font-size: 16px; }
        .price { font-size: 15px; font-weight: 600; margin-top: 4px; }
        .qty { display: flex; align-items: center; gap: 10px; margin: 0; }
        .qty button { width: 24px; height: 24px; border: none; background: #4a4f2a; color: #fff;
                      border-radius: 4px; font-size: 14px; line-height: 1; cursor: pointer; padding: 0; }
        .qty span { font-size: 13px; min-width: 18px; text-align: center; }
        .del { margin: 0; }
        .del button { width: 46px; height: 46px; border-radius: 10px; background: #f7c9c9; border: 1px solid #e08a8a; cursor: pointer; }
        .del svg { width: 20px; height: 20px; stroke: #b33; fill: none; stroke-width: 1.7; }

        .empty { text-align: center; color: #888; padding: 70px 0; font-size: 15px; }
        .empty a { color: #6b6b3a; }

        .bar { position: fixed; left: 0; right: 0; bottom: 0; background: #fff; border-top: 1px solid #f3c9d0;
               padding: 14px var(--pad-x); }
        .bar-in { display: flex; justify-content: space-between; align-items: center; gap: 12px; margin: 0; }
        .all { display: flex; align-items: center; gap: 8px; font-size: 13px; cursor: pointer; }
        .total-box { display: flex; align-items: center; gap: 20px; }
        .total { font-size: 16px; }
        .checkout { background: #3d3d2f; color: #fff; border: none; border-radius: 6px;
                    padding: 12px 30px; font-size: 12px; cursor: pointer; }
        .checkout:disabled { opacity: .4; cursor: not-allowed; }

        @media (max-width: 600px) {
            .item { gap: 12px; padding: 14px; min-height: 120px; }
            .thumb { width: 72px; height: 96px; }
            .name { font-size: 14px; }
            .del button { width: 38px; height: 38px; }
            .total-box { gap: 12px; }
            .checkout { padding: 11px 16px; }
        }
    </style>
</head>
<body class="cust">

<%@ include file="/WEB-INF/jspf/cust_header.jspf" %>

    <div class="cust-main">

        <% if (err != null) { %><div class="msg"><%= esc(err) %></div><% } %>

        <% if (items.isEmpty()) { %>
            <div class="empty">Cart Is Empty.<br><a href="ShopServlet">Click to go to Shop.</a></div>
        <% } %>

        <% for (CartItem ci : items) {
               Product p = ci.getProduct();
               String img = p.getProdImage(); %>
            <div class="row">
                <div class="item">
                    <input type="checkbox" class="pick" value="<%= esc(p.getProdID()) %>"
                           data-price="<%= p.getProdPrice() %>" data-qty="<%= ci.getQuantity() %>">

                    <div class="thumb">
                        <% if (img != null && !img.trim().isEmpty()) { %>
                            <img src="images/products/<%= esc(img) %>" alt="<%= esc(p.getProdName()) %>">
                        <% } %>
                    </div>

                    <div class="info">
                        <div>
                            <div class="name"><%= esc(p.getProdName()) %></div>
                            <div class="price">RM <%= price(p.getProdPrice()) %></div>
                        </div>

                        <form class="qty" action="CartServlet" method="post">
                            <input type="hidden" name="prodID" value="<%= esc(p.getProdID()) %>">
                            <button type="submit" name="action" value="inc" title="ADD">+</button>
                            <span><%= ci.getQuantity() %></span>
                            <button type="submit" name="action" value="dec" title="MINUS">&minus;</button>
                        </form>
                    </div>
                </div>

                <form class="del" action="CartServlet" method="post">
                    <input type="hidden" name="prodID" value="<%= esc(p.getProdID()) %>">
                    <button type="submit" name="action" value="remove" title="REMOVES">
                        <svg viewBox="0 0 24 24"><path d="M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3"/></svg>
                    </button>
                </form>
            </div>
        <% } %>
    </div>

    <% if (!items.isEmpty()) { %>
    <div class="bar">
        <form class="bar-in" id="checkoutForm" action="CheckoutServlet" method="post">
            <label class="all"><input type="checkbox" class="pick" id="pickAll"> All</label>
            <div class="total-box">
                <div class="total" id="total">RM 0</div>
                <button type="submit" class="checkout" id="checkoutBtn" disabled>Check Out (0)</button>
            </div>
        </form>
    </div>
    <% } %>

    <script>
        var KEY = 'ahCartSelected';
        var boxes = Array.prototype.slice.call(document.querySelectorAll('.row .pick'));
        var pickAll = document.getElementById('pickAll');
        var totalEl = document.getElementById('total');
        var btn = document.getElementById('checkoutBtn');
        var form = document.getElementById('checkoutForm');

        function fmt(v) { return v % 1 === 0 ? v.toFixed(0) : v.toFixed(2); }

        function save() {
            try {
                var ids = boxes.filter(function (b) { return b.checked; }).map(function (b) { return b.value; });
                sessionStorage.setItem(KEY, JSON.stringify(ids));
            } catch (e) {}
        }

        function recalc() {
            var sum = 0, n = 0;
            boxes.forEach(function (b) {
                if (b.checked) {
                    sum += parseFloat(b.dataset.price) * parseInt(b.dataset.qty, 10);
                    n++;
                }
            });
            if (totalEl) totalEl.textContent = 'RM ' + fmt(sum);
            if (btn) { btn.textContent = 'Check Out (' + n + ')'; btn.disabled = (n === 0); }
            if (pickAll) pickAll.checked = (boxes.length > 0 && n === boxes.length);
            save();
        }

        // Pulihkan pilihan lepas halaman reload (selepas tekan + atau -). Kali pertama: pilih semua.
        (function restore() {
            var saved = null;
            try { saved = sessionStorage.getItem(KEY); } catch (e) {}
            var ids = saved === null ? null : JSON.parse(saved);
            boxes.forEach(function (b) {
                b.checked = (ids === null) ? true : ids.indexOf(b.value) !== -1;
            });
            recalc();
        })();

        boxes.forEach(function (b) { b.addEventListener('change', recalc); });

        if (pickAll) {
            pickAll.addEventListener('change', function () {
                boxes.forEach(function (b) { b.checked = pickAll.checked; });
                recalc();
            });
        }

        // Masa Check Out: hantar prodID item yang dipilih sahaja
        if (form) {
            form.addEventListener('submit', function (ev) {
                var selected = boxes.filter(function (b) { return b.checked; });
                if (selected.length === 0) { ev.preventDefault(); return; }
                selected.forEach(function (b) {
                    var h = document.createElement('input');
                    h.type = 'hidden'; h.name = 'prodID'; h.value = b.value;
                    form.appendChild(h);
                });
            });
        }
    </script>
    <script src="js/logout.js"></script>
</body>
</html>