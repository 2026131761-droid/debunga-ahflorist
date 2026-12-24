<%@ page contentType="text/html; charset=UTF-8"
         import="java.util.List, java.text.SimpleDateFormat, java.net.URLEncoder,model.OrderRow,model.OrderLine" %>
<%!
    // Pending -> processing, Completed -> out for delivery, Delivered -> delivered
    private String statusLabel(String s) {
        if ("Pending".equals(s))   return "processing";
        if ("Completed".equals(s)) return "out for delivery";
        if ("Delivered".equals(s)) return "delivered";
        return s;
    }

    private String statusClass(String s) {
        if ("Pending".equals(s))   return "s-processing";
        if ("Completed".equals(s)) return "s-shipping";
        return "s-delivered";
    }

    // "10:00" -> "10 am", "14:30" -> "2:30 pm", "00:00" -> "post"
    private String time12(String hhmm) {
        if (hhmm == null || hhmm.trim().isEmpty()) return "";
        if ("00:00".equals(hhmm)) return "post";
        try {
            String[] p = hhmm.split(":");
            int h = Integer.parseInt(p[0]);
            int m = Integer.parseInt(p[1]);
            String ap = h >= 12 ? "pm" : "am";
            int h12 = (h % 12 == 0) ? 12 : h % 12;
            return m == 0 ? h12 + " " + ap : h12 + ":" + String.format("%02d", m) + " " + ap;
        } catch (Exception e) {
            return hhmm;
        }
    }
%>
<%
    response.setHeader("Cache-Control", "no-store, no-cache, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);

    if (!"staff".equals(session.getAttribute("userRole"))) {
        response.sendRedirect("staff_login.jsp");
        return;
    }

    @SuppressWarnings("unchecked")
    List<OrderRow> rows = (List<OrderRow>) request.getAttribute("rows");
    int[] counters = (int[]) request.getAttribute("counters");
    if (rows == null || counters == null) {          // opened directly, not through OrderMgmntServlet
        response.sendRedirect("OrderMgmtServlet");
        return;
    }

    String q    = (String) request.getAttribute("q");
    int pageNo  = (Integer) request.getAttribute("page");
    int pages   = (Integer) request.getAttribute("pages");
    int total   = (Integer) request.getAttribute("total");
    int size    = (Integer) request.getAttribute("pageSize");

    String flashOk  = (String) session.getAttribute("flashOk");
    String flashErr = (String) session.getAttribute("flashErr");
    session.removeAttribute("flashOk");
    session.removeAttribute("flashErr");

    String qParam = URLEncoder.encode(q, "UTF-8");
    SimpleDateFormat df = new SimpleDateFormat("d / M / yy");

    String activePage = "orders";                    // used by the sidebar
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Order Management - AH Florist</title>
    <link rel="stylesheet" href="css/staff.css">
    <style>
        .cards { display: grid; grid-template-columns: repeat(3, 1fr); gap: 16px; margin-bottom: 26px; }
        .card { background: #fff; border: 1px solid #d6c98a; border-radius: 14px; padding: 14px 18px 12px; }
        .card .lbl { font-size: var(--fs-body); color: #555; }
        .card .val { font-size: var(--fs-stat); font-weight: 500; margin-top: 4px; color: #3d4a2a; }

        .col-status { text-align: center; }
        .item div { white-space: nowrap; }
        .delivery small { display: block; font-size: var(--fs-small); color: #777; }

        /* Payment column */
        .pay .method { font-weight: 500; }
        .pay .ref { display: block; color: #555; font-size: var(--fs-small); margin-top: 2px; word-break: break-all; }
        .pay .amt { display: block; color: #777; font-size: var(--fs-small); margin-top: 2px; }
        .paybadge { display: inline-block; margin-top: 4px; border-radius: 10px; padding: 2px 10px; font-size: var(--fs-small); text-transform: uppercase; letter-spacing: .4px; }
        .pay-paid    { background: #cfe3bf; color: #3b5a2a; }
        .pay-pending { background: #f3e6b0; color: #7a6212; }
        .nopay { color: #aaa; }

        select.st {
            appearance: none; -webkit-appearance: none;
            border: none; border-radius: 14px; padding: 6px 24px 6px 14px; min-width: 126px;
            font-size: var(--fs-small); font-family: inherit; color: #555; cursor: pointer; text-align: center;
            background-image: url("data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='10' height='6'><path d='M1 1l4 4 4-4' fill='none' stroke='%23555' stroke-width='1.4'/></svg>");
            background-repeat: no-repeat; background-position: right 9px center;
        }
        .s-processing { background-color: #dcdcdc; }
        .s-shipping   { background-color: #ece3a8; }
        .badge-delivered { display: inline-block; background: #c5d19a; color: #4a5a2a; border-radius: 14px; padding: 6px 22px; font-size: var(--fs-small); }
        .stform { margin: 0; }

        /* Dropdown status yang cantik (Chrome / Edge) */
        select.st, select.st::picker(select) { appearance: base-select; }
        select.st { justify-content: center; min-height: 0; line-height: 1.4; }
        select.st::picker-icon { display: none; }

        select.st::picker(select) {
            background: #fff; border: 1px solid #d6c98a; border-radius: 12px; padding: 6px;
            margin-top: 6px; min-width: 150px; box-shadow: 0 8px 20px rgba(0,0,0,.15);
        }
        select.st option {
            justify-content: center; margin: 3px 0; padding: 7px 14px; min-height: 0;
            border-radius: 14px; font-size: var(--fs-small); color: #555; cursor: pointer;
        }
        select.st option::checkmark { display: none; }
        select.st option[value="Pending"]   { background: #dcdcdc; }
        select.st option[value="Completed"] { background: #ece3a8; }
        select.st option[value="Delivered"] { background: #c5d19a; color: #4a5a2a; }
        select.st option:hover,
        select.st option:focus-visible { filter: brightness(.93); outline: none; }
        select.st option:checked { font-weight: 600; }

        /* Popup confirm delivered */
        .cf-overlay { position: fixed; inset: 0; background: rgba(0,0,0,.45); display: none;
                      align-items: center; justify-content: center; z-index: 9999; padding: 16px; }
        .cf-overlay.show { display: flex; }
        .cf-box { background: #fff; border-radius: 14px; padding: 30px 34px; width: 360px; max-width: 100%;
                  text-align: center; box-shadow: 0 6px 24px rgba(0,0,0,.2); }
        .cf-box h3 { margin: 0 0 10px; font-family: Georgia, serif; font-weight: 400; letter-spacing: 1px;
                     color: #7a6e45; font-size: 18px; }
        .cf-box p { margin: 0 0 22px; font-size: 13px; color: #555; line-height: 1.6; }
        .cf-btns { display: flex; gap: 10px; justify-content: center; }
        .cf-btns button { padding: 9px 28px; border-radius: 6px; font-size: 12px; font-family: inherit; cursor: pointer; }
        .cf-no  { background: #e6e9e0; color: #3d3d2f; border: 1px solid #c9cfb4; }
        .cf-yes { background: #26352a; color: #fff; border: 1px solid #26352a; }

        @media (max-width: 900px) { .cards { grid-template-columns: 1fr; } }
    </style>
</head>
<body class="staff">

<%@ include file="/WEB-INF/jspf/staff_header.jspf" %>

        <h1 class="pagetitle">Order Management</h1>

        <div class="cards">
            <div class="card"><div class="lbl">New Today</div><div class="val"><%= counters[0] %></div></div>
            <div class="card"><div class="lbl">In Progress</div><div class="val"><%= counters[1] %></div></div>
            <div class="card"><div class="lbl">Delivered</div><div class="val"><%= counters[2] %></div></div>
        </div>

        <% if (flashOk != null)  { %><div class="msg ok"><%= esc(flashOk) %></div><% } %>
        <% if (flashErr != null) { %><div class="msg err"><%= esc(flashErr) %></div><% } %>

        <div id="results">
        <% if (!q.isEmpty()) { %>
            <div style="font-size:12px;color:#666;margin-bottom:10px">
                <%= total %> result<%= total == 1 ? "" : "s" %> for "<%= esc(q) %>"
                <a class="clear" href="OrderMgmtServlet">Clear search</a>
            </div>
        <% } %>

        <div class="tablebox">
            <table>
                <thead>
                    <tr>
                        <th>Order ID</th>
                        <th>Customer</th>
                        <th>Item</th>
                        <th>Payment</th>
                        <th>Delivery</th>
                        <th class="col-status">Status</th>
                    </tr>
                </thead>
                <tbody>
                <% for (OrderRow r : rows) {
                       String st = r.getStatus();
                       boolean hasPay = (r.getPayMethod() != null || r.getPayStatus() != null || r.getPayReference() != null);
                       String ps = (r.getPayStatus() == null) ? "" : r.getPayStatus().toLowerCase(); %>
                    <tr>
                        <td><%= esc(r.getOrderID()) %></td>
                        <td><%= esc(r.getCustName()) %></td>
                        <td class="item">
                            <% for (OrderLine l : r.getLines()) { %>
                                <div><%= esc(l.getProdName()) %> <%= l.getQuantity() %>x</div>
                            <% } %>
                        </td>
                        <td class="pay">
                            <% if (hasPay) { %>
                                <span class="method"><%= esc(r.getPayMethod()) %></span>
                                <% if (r.getPayReference() != null && !r.getPayReference().trim().isEmpty()) { %>
                                    <span class="ref">Ref: <%= esc(r.getPayReference()) %></span>
                                <% } %>
                                <span class="amt">RM <%= String.format("%.2f", r.getPayAmount()) %></span>
                                <span class="paybadge <%= "paid".equals(ps) ? "pay-paid" : "pay-pending" %>"><%= esc(ps.isEmpty() ? "pending" : ps) %></span>
                            <% } else { %>
                                <span class="nopay">-</span>
                            <% } %>
                        </td>
                        <td class="delivery">
                            <%= r.getReqDate() == null ? "-" : df.format(r.getReqDate()) %>
                            <small><%= esc(time12(r.getReqTime())) %></small>
                        </td>
                        <td class="col-status">
                            <% if ("Delivered".equals(st)) { %>
                                <span class="badge-delivered">delivered</span>
                            <% } else { %>
                                <form class="stform" action="OrderMgmtServlet" method="post">
                                    <input type="hidden" name="orderID" value="<%= esc(r.getOrderID()) %>">
                                    <input type="hidden" name="q" value="<%= esc(q) %>">
                                    <input type="hidden" name="page" value="<%= pageNo %>">
                                    <select class="st <%= statusClass(st) %>" name="status"
                                            data-current="<%= esc(st) %>" data-order="<%= esc(r.getOrderID()) %>">
                                        <% if ("Pending".equals(st)) { %>
                                            <option value="Pending" selected>processing</option>
                                        <% } %>
                                        <option value="Completed" <%= "Completed".equals(st) ? "selected" : "" %>>out for delivery</option>
                                        <option value="Delivered">delivered</option>
                                    </select>
                                </form>
                            <% } %>
                        </td>
                    </tr>
                <% } %>
                </tbody>
            </table>

            <% if (rows.isEmpty()) { %>
                <div class="empty"><%= q.isEmpty() ? "No orders yet." : "No orders match your search." %></div>
            <% } %>
        </div>

        <% if (total > 0) {
               int from = (pageNo - 1) * size + 1;
               int to = Math.min(pageNo * size, total); %>
            <div class="pager">
                <span>Showing <%= from %>&ndash;<%= to %> of <%= total %></span>
                <span>
                    <% if (pageNo > 1) { %>
                        <a href="OrderMgmtServlet?q=<%= qParam %>&page=<%= pageNo - 1 %>">&larr; Previous</a>
                    <% } else { %>
                        <span class="off">&larr; Previous</span>
                    <% } %>
                    &nbsp;Page <%= pageNo %> of <%= pages %>&nbsp;
                    <% if (pageNo < pages) { %>
                        <a href="OrderMgmtServlet?q=<%= qParam %>&page=<%= pageNo + 1 %>">Next &rarr;</a>
                    <% } else { %>
                        <span class="off">Next &rarr;</span>
                    <% } %>
                </span>
            </div>
        <% } %>
        </div>

        <div class="cf-overlay" id="cfOverlay">
            <div class="cf-box" role="dialog" aria-modal="true" aria-labelledby="cfTitle">
                <h3 id="cfTitle">AH FLORIST</h3>
                <p id="cfText"></p>
                <div class="cf-btns">
                    <button type="button" class="cf-no" id="cfNo">Cancel</button>
                    <button type="button" class="cf-yes" id="cfYes">Yes</button>
                </div>
            </div>
        </div>

<%@ include file="/WEB-INF/jspf/staff_footer.jspf" %>

<script>
    // Submit the form as soon as a status is picked. Ask first before marking as delivered.
    (function () {
        var overlay = document.getElementById('cfOverlay');
        var text = document.getElementById('cfText');
        var noBtn = document.getElementById('cfNo');
        var yesBtn = document.getElementById('cfYes');
        var pending = null;                       // dropdown yang tengah tunggu jawapan
        var results = document.getElementById('results');

        function cancel() {
            if (pending) pending.value = pending.dataset.current;
            pending = null;
            overlay.classList.remove('show');
        }

        results.addEventListener('change', function (e) {
            var sel = e.target;
            if (!sel.matches('select.st')) return;
            if (sel.value !== 'Delivered') {
                sel.form.submit();
                return;
            }
            pending = sel;
            text.textContent = 'Are you sure ' + sel.dataset.order
                    + ' is delivered? This action cannot be undone.';
            overlay.classList.add('show');
            noBtn.focus();
        });

        yesBtn.addEventListener('click', function () {
            if (!pending) return;
            yesBtn.disabled = true;
            pending.form.submit();
        });
        noBtn.addEventListener('click', cancel);
        overlay.addEventListener('click', function (e) { if (e.target === overlay) cancel(); });
        document.addEventListener('keydown', function (e) { if (e.key === 'Escape' && pending) cancel(); });

        // Cari terus masa user tengah taip
        var box = document.querySelector('input[name="q"]:not([type="hidden"])');
        var timer = null;
        var latest = 0;

        function liveSearch() {
            var mine = ++latest;
            var url = 'OrderMgmtServlet?q=' + encodeURIComponent(box.value.trim());

            fetch(url)
                .then(function (r) { return r.text(); })
                .then(function (html) {
                    if (mine !== latest) return;          // jawapan lama, abaikan
                    var fresh = new DOMParser().parseFromString(html, 'text/html').getElementById('results');
                    if (!fresh) { window.location.href = url; return; }
                    results.innerHTML = fresh.innerHTML;
                    history.replaceState(null, '', url);
                })
                .catch(function (err) { console.error(err); });
        }

        if (box) {
            box.addEventListener('input', function () {
                clearTimeout(timer);
                timer = setTimeout(liveSearch, 250);
            });
            if (box.form) {
                box.form.addEventListener('submit', function (e) {
                    e.preventDefault();
                    clearTimeout(timer);
                    liveSearch();
                });
            }
        }
    })();
</script>
<script src="js/logout.js"></script>
</body>
</html>