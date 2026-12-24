<%@ page contentType="text/html; charset=UTF-8"
         import="java.util.List, java.text.SimpleDateFormat, java.util.Locale,model.Order,model.OrderLine" %>
<%!
    private String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;")
                .replace(">", "&gt;").replace("\"", "&quot;");
    }

    private String money(double v) { return String.format("%.2f", v); }

    // Pending -> Preparing, Completed -> To Receive, Delivered -> Completed
    private String label(String status) {
        if ("Pending".equals(status))   return "Preparing";
        if ("Completed".equals(status)) return "To Receive";
        if ("Delivered".equals(status)) return "Completed";
        return status;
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
    List<Order> orders = (List<Order>) request.getAttribute("orders");
    if (orders == null) {
        response.sendRedirect("PurchaseServlet");
        return;
    }
    String tab = (String) request.getAttribute("tab");
    if (tab == null) tab = "all";

    String userName = (String) session.getAttribute("userName");
    String initial = (userName == null || userName.trim().isEmpty()) ? "?" : userName.trim().substring(0, 1).toUpperCase();

    SimpleDateFormat df = new SimpleDateFormat("d MMM yyyy", Locale.ENGLISH);
    SimpleDateFormat tf = new SimpleDateFormat("HH:mm", Locale.ENGLISH);

    String activePage = "profile";
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>My Purchase - AH Florist</title>
    <link rel="stylesheet" href="css/cust.css">
    <style>
        .pcard { display: grid; grid-template-columns: 230px minmax(0, 1fr); background: #fff; border-radius: 16px;
                 box-shadow: 0 2px 10px rgba(0,0,0,.08); overflow: hidden; }
        .side { padding: 36px 24px; border-right: 1px solid #e3e3d8; text-align: center; }
        .avatar { width: 100px; height: 100px; border-radius: 50%; margin: 0 auto 26px;
                  background: linear-gradient(135deg, #8b8756, #3f4228); color: #fff; font-family: Georgia, serif;
                  font-size: 42px; display: flex; align-items: center; justify-content: center; }
        .side nav a { display: block; font-size: 13px; color: #5a5a2a; text-decoration: none; margin-bottom: 14px; }
        .side nav a.active { text-decoration: underline; color: #888; }
        .content { padding: 36px 44px 46px; min-width: 0; }
        .content h1 { font-size: 18px; font-weight: 500; color: #5a5a2a; margin: 0 0 3px; }
        .content p.sub { font-size: 12px; color: #666; margin: 0 0 20px; }

        .tabs { display: flex; flex-wrap: wrap; justify-content: space-around; gap: 10px 20px; background: #fff; border-radius: 8px;
                box-shadow: 0 2px 10px rgba(0,0,0,.12); padding: 14px 12px; margin-bottom: 20px; }
        .tabs a { font-size: 12px; letter-spacing: .5px; color: #5a5a2a; text-decoration: none; }
        .tabs a.active { text-decoration: underline; font-weight: 600; }

        .order { background: #fff; border-radius: 12px; box-shadow: 0 2px 10px rgba(0,0,0,.12); padding: 18px 22px; margin-bottom: 16px; }
        .ohead { display: flex; justify-content: space-between; gap: 10px; font-size: 12px; color: #888; margin-bottom: 12px; }
        .status { font-size: 13px; color: #7a9a5a; white-space: nowrap; }
        .line { display: flex; gap: 16px; padding: 8px 0; }
        .thumb { width: 76px; height: 100px; background: #e4e4e4; flex-shrink: 0; box-shadow: 0 2px 6px rgba(0,0,0,.2); }
        .thumb img { width: 100%; height: 100%; object-fit: cover; display: block; }
        .linfo { flex: 1; min-width: 0; display: flex; flex-direction: column; justify-content: space-between; }
        .lname { font-size: 14px; }
        .lqty { font-size: 12px; color: #777; margin-top: 2px; }
        .btns { display: flex; gap: 8px; margin: 0; align-items: center; }
        .btn { font-size: 11px; padding: 7px 16px; border-radius: 4px; border: none; cursor: pointer; text-decoration: none; font-family: inherit; }
        body.cust .btn-buy { background: linear-gradient(90deg, #8b8756, #3f4228); color: #fff; border-radius: 30px; }
        body.cust .btn-rate { background: #eeeee4; color: #3f4228; border: 1px solid #c9c7a8; border-radius: 30px; }
        .ofoot { display: flex; justify-content: space-between; align-items: center; gap: 10px; margin-top: 8px; padding-top: 10px; border-top: 1px solid #eee; font-size: 12px; color: #888; }
        .ototal { font-size: 15px; color: #3d3d2f; white-space: nowrap; }

        /* Butiran order */
        .odetails { margin-top: 12px; }
        .odetails summary { display: inline-block; list-style: none; cursor: pointer; font-size: 12px; letter-spacing: .4px;
                            background: #eeeee4; color: #3f4228; border: 1px solid #c9c7a8; border-radius: 30px; padding: 7px 18px; }
        .odetails summary::-webkit-details-marker { display: none; }
        .odetails summary:hover { filter: brightness(.96); }
        .odetails[open] summary { background: linear-gradient(90deg, #8b8756, #3f4228); color: #fff; border-color: transparent; }
        .dbox { margin-top: 14px; padding: 16px 18px; background: #fafaf6; border: 1px solid #c9c7a8; border-radius: 10px; font-size: 13px; color: #444; }
        .dbox h4 { font-size: 13px; font-weight: 600; color: #3f4228; margin: 0 0 10px; }
        .dtable { width: 100%; border-collapse: collapse; margin-bottom: 14px; }
        .dtable th { text-align: left; font-weight: 500; font-size: 11px; color: #888; padding: 0 0 6px; border-bottom: 1px solid #e3e3d8; }
        .dtable td { padding: 8px 0; border-bottom: 1px solid #e3e3d8; vertical-align: top; }
        .dtable .n { text-align: right; white-space: nowrap; padding-left: 12px; }
        .dsum { display: grid; grid-template-columns: 1fr auto; row-gap: 6px; margin-bottom: 16px; }
        .dsum .tot { border-top: 1px solid #e3e3d8; padding-top: 8px; font-weight: 600; font-size: 14px; }
        .dinfo { display: grid; grid-template-columns: 130px 1fr; row-gap: 8px; }
        .dinfo .k { color: #888; }
        .dinfo .addr { white-space: pre-line; overflow-wrap: anywhere; }

        .empty { color: #888; font-size: 14px; padding: 40px 0; text-align: center; }

        @media (max-width: 800px) {
            .pcard { grid-template-columns: 1fr; }
            .side { border-right: none; border-bottom: 1px solid #e3e3d8; padding: 20px 24px;
                    display: flex; align-items: center; gap: 20px; text-align: left; }
            .avatar { width: 64px; height: 64px; font-size: 28px; margin: 0; flex-shrink: 0; }
            .side nav { display: flex; gap: 20px; flex-wrap: wrap; }
            .side nav a { margin: 0; }
            .content { padding: 26px 24px 34px; }
        }
        @media (max-width: 600px) {
            .content { padding: 22px 14px 30px; }
            .order { padding: 14px; }
            .thumb { width: 64px; height: 86px; }
            .tabs { justify-content: flex-start; }
            .dbox { padding: 14px; }
            .dinfo { grid-template-columns: 105px 1fr; }
        }
    </style>
</head>
<body class="cust">

<%@ include file="/WEB-INF/jspf/cust_header.jspf" %>

    <div class="cust-main">
      <div class="pcard">
        <aside class="side">
            <div class="avatar"><%= esc(initial) %></div>
            <nav>
                <a href="ProfileServlet">My Profile</a>
                <a href="PurchaseServlet" class="active">My Purchase</a>
            </nav>
        </aside>

        <div class="content">
            <h1>My Purchase</h1>
            <p class="sub">Track your purchase !</p>

            <div class="tabs">
                <a href="PurchaseServlet?tab=all"       class="<%= "all".equals(tab)       ? "active" : "" %>">ALL</a>
                <a href="PurchaseServlet?tab=preparing" class="<%= "preparing".equals(tab) ? "active" : "" %>">PREPARING</a>
                <a href="PurchaseServlet?tab=receive"   class="<%= "receive".equals(tab)   ? "active" : "" %>">TO RECEIVE</a>
                <a href="PurchaseServlet?tab=completed" class="<%= "completed".equals(tab) ? "active" : "" %>">COMPLETED</a>
            </div>

            <% if (orders.isEmpty()) { %>
                <div class="empty">No orders in this list.</div>
            <% } %>

            <% for (Order o : orders) {
                   boolean delivered = "Delivered".equals(o.getStatus());
                   double subtotal = 0;
                   for (OrderLine sl : o.getLines()) subtotal += sl.getPrice() * sl.getQuantity();
                   double deliveryFee = Math.max(0, o.getTotal() - subtotal);
                   String reqDate = o.getReqDate() == null ? "-" : df.format(o.getReqDate());
                   boolean hasTime = o.getReqTime() != null && !"00:00".equals(o.getReqTime());
                   boolean hasDelivered = delivered && o.getDeliveredAt() != null;
                   String delDate = hasDelivered ? df.format(o.getDeliveredAt()) : "-";
                   String delTime = hasDelivered ? tf.format(o.getDeliveredAt()) : "-";
                   String addr = (o.getCustAddress() == null || o.getCustAddress().trim().isEmpty()) ? "-" : o.getCustAddress().trim();
                   String msg  = (o.getDetails() == null) ? "" : o.getDetails().trim(); %>
                <div class="order">
                    <div class="ohead">
                        <span>Order <%= esc(o.getOrderID()) %> &middot; <%= df.format(o.getOrderDate()) %></span>
                        <span class="status"><%= esc(label(o.getStatus())) %></span>
                    </div>

                    <% for (OrderLine l : o.getLines()) {
                           String img = l.getProdImage(); %>
                        <div class="line">
                            <div class="thumb">
                                <% if (img != null && !img.trim().isEmpty()) { %>
                                    <img src="images/products/<%= esc(img) %>" alt="<%= esc(l.getProdName()) %>">
                                <% } %>
                            </div>
                            <div class="linfo">
                                <div>
                                    <div class="lname"><%= esc(l.getProdName()) %></div>
                                    <div class="lqty">x<%= l.getQuantity() %></div>
                                </div>

                                <% if (delivered) { %>
                                    <div class="btns">
                                        <form class="btns" action="CartServlet" method="post">
                                            <input type="hidden" name="prodID" value="<%= esc(l.getProdID()) %>">
                                            <input type="hidden" name="qty" value="<%= l.getQuantity() %>">
                                            <button class="btn btn-buy" type="submit" name="action" value="buy">Buy Again</button>
                                        </form>
                                        <% if (l.isReviewed()) { %>
                                            <span class="btn btn-rate" style="opacity:.6;cursor:default">Reviewed</span>
                                        <% } else { %>
                                            <a class="btn btn-rate" href="ProdViewServlet?id=<%= esc(l.getProdID()) %>&order=<%= esc(o.getOrderID()) %>#write">Rate</a>
                                        <% } %>
                                    </div>
                                <% } %>
                            </div>
                        </div>
                    <% } %>

                    <div class="ofoot">
                        <% if (hasDelivered) { %>
                            <span>Delivered: <%= delDate %>, <%= delTime %></span>
                        <% } else { %>
                            <span>Delivery: <%= reqDate %><%= hasTime ? ", " + esc(o.getReqTime()) : "" %></span>
                        <% } %>
                        <span class="ototal">RM <%= money(o.getTotal()) %></span>
                    </div>

                    <details class="odetails">
                        <summary>View Details</summary>
                        <div class="dbox">
                            <h4>Items</h4>
                            <table class="dtable">
                                <thead>
                                    <tr><th>Bouquet</th><th class="n">Price</th><th class="n">Qty</th><th class="n">Amount</th></tr>
                                </thead>
                                <tbody>
                                <% for (OrderLine l : o.getLines()) { %>
                                    <tr>
                                        <td><%= esc(l.getProdName()) %></td>
                                        <td class="n">RM <%= money(l.getPrice()) %></td>
                                        <td class="n">x<%= l.getQuantity() %></td>
                                        <td class="n">RM <%= money(l.getPrice() * l.getQuantity()) %></td>
                                    </tr>
                                <% } %>
                                </tbody>
                            </table>

                            <div class="dsum">
                                <div>Item Subtotal</div><div>RM <%= money(subtotal) %></div>
                                <div>Delivery Fee</div><div>RM <%= money(deliveryFee) %></div>
                                <div class="tot">Total</div><div class="tot">RM <%= money(o.getTotal()) %></div>
                            </div>

                            <h4>Delivery</h4>
                            <div class="dinfo">
                                <div class="k">Address</div><div class="addr"><%= esc(addr) %></div>
                                <div class="k">Requested date</div><div><%= reqDate %></div>
                                <div class="k">Requested time</div><div><%= hasTime ? esc(o.getReqTime()) : "-" %></div>
                                <% if (delivered) { %>
                                    <div class="k">Delivered date</div><div><%= delDate %></div>
                                    <div class="k">Delivered time</div><div><%= delTime %></div>
                                <% } %>
                                <% if (!msg.isEmpty()) { %>
                                    <div class="k">Message to seller</div><div class="addr"><%= esc(msg) %></div>
                                <% } %>
                            </div>
                        </div>
                    </details>
                </div>
            <% } %>
        </div>
      </div>
    </div>
    <script src="js/logout.js"></script>
</body>
</html>