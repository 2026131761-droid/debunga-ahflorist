<%@ page contentType="text/html; charset=UTF-8" import="model.Order, java.text.SimpleDateFormat, java.util.Locale" %>
<%!
    private String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;")
                .replace(">", "&gt;").replace("\"", "&quot;");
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

    Order o = (Order) session.getAttribute("lastOrder");
    if (o == null) {                    // refresh atau buka terus
        response.sendRedirect("ShopServlet");
        return;
    }
    session.removeAttribute("lastOrder");

    String reqDate = new SimpleDateFormat("d MMMM yyyy (EEEE)", Locale.ENGLISH).format(o.getReqDate());
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Order Placed - AH Florist</title>
    <link rel="stylesheet" href="css/cust.css">
    <style>
        body { display: flex; align-items: center; justify-content: center; padding: var(--gap); }
        .card { background: #fff; border-radius: 14px; box-shadow: 0 2px 10px rgba(0,0,0,.1); padding: 40px 38px; max-width: 520px; width: 100%; text-align: center; }
        .tick { width: 56px; height: 56px; border-radius: 50%; background: #e5f0dc; color: #3b5a2a; font-size: 28px;
                display: flex; align-items: center; justify-content: center; margin: 0 auto 14px; }
        h1 { font-family: Georgia, serif; font-weight: normal; font-size: 26px; margin: 0 0 6px; }
        p.sub { font-size: 13px; color: #777; margin: 0 0 22px; }
        .kv { display: grid; grid-template-columns: 120px 1fr; row-gap: 10px; text-align: left; font-size: 13px; margin-bottom: 24px; }
        .kv .k { color: #888; }
        .kv div { overflow-wrap: anywhere; }
        .btn { display: inline-block; background: #3d3d2f; color: #fff; text-decoration: none; padding: 12px 28px;
               border-radius: 6px; font-size: 13px; }
        .btn:hover { background: #4a4f2a; }

        @media (max-width: 600px) {
            .card { padding: 28px 20px; }
            .kv { grid-template-columns: 100px 1fr; }
        }
    </style>
</head>
<body class="cust">
    <div class="card">
        <div class="tick">&#10003;</div>
        <h1>Order placed</h1>
        <p class="sub">Thank you! Your order is awaiting confirmation by our staff.</p>

        <div class="kv">
            <div class="k">Order ID</div><div><%= esc(o.getOrderID()) %></div>
            <div class="k">Status</div><div><%= esc(o.getStatus()) %></div>
            <div class="k">Items</div><div><%= o.getQuantity() %></div>
            <div class="k">Total paid</div><div>RM <%= String.format("%.2f", o.getTotal()) %></div>
            <div class="k">Payment</div><div><%= esc(o.getPayMethod()) %> (<%= esc(o.getPayReference()) %>)</div>
            <div class="k">Delivery</div><div><%= esc(reqDate) %>, <%= esc(o.getReqTime()) %></div>
        </div>

        <a class="btn" href="ShopServlet">Continue Shopping</a>
    </div>
</body>
</html>