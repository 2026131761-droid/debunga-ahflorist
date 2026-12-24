<%@ page contentType="text/html; charset=UTF-8" import="java.util.Locale,model.SalesStats, util.Json" %>
<%!
    private String money(double v) {
        return String.format(Locale.US, "%,.0f", v);
    }

    // Perubahan peratus berbanding tempoh sebelum
    private String delta(double cur, double prev) {
        if (prev == 0 && cur == 0) return "<span class=\"delta flat\">&ndash;</span>";
        if (prev == 0)             return "<span class=\"delta up\">&#9650; New</span>";
        double pct = (cur - prev) / prev * 100.0;
        String cls = pct >= 0 ? "up" : "down";
        String arrow = pct >= 0 ? "&#9650;" : "&#9660;";
        return "<span class=\"delta " + cls + "\">" + arrow + " "
             + String.format(Locale.US, "%.1f", Math.abs(pct)) + "%</span>";
    }

    // Perubahan dalam mata peratusan (untuk repeat customers)
    private String deltaPts(double cur, double prev) {
        double diff = cur - prev;
        if (Math.abs(diff) < 0.05) return "<span class=\"delta flat\">&ndash;</span>";
        String cls = diff >= 0 ? "up" : "down";
        String arrow = diff >= 0 ? "&#9650;" : "&#9660;";
        return "<span class=\"delta " + cls + "\">" + arrow + " "
             + String.format(Locale.US, "%.1f", Math.abs(diff)) + " pts</span>";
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

    SalesStats stats = (SalesStats) request.getAttribute("stats");
    if (stats == null) {           
        response.sendRedirect("StaffDashboardServlet");
        return;
    }

    String activePage = "analytics";      // diguna oleh sidebar
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Sales Analytics - AH Florist</title>
    <link rel="stylesheet" href="css/staff.css">
    <style>
        .kpis { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; margin-bottom: 26px; }
        .kpi { background: #fff; border: 1px solid #d6c98a; border-radius: 14px; padding: 12px 16px 12px; }
        .kpi .lbl { font-size: 10px; color: #777; }
        .kpi .val { font-size: 22px; font-weight: 500; margin: 4px 0 2px; }
        .delta { font-size: 9px; }
        .delta.up { color: #2e9e55; }
        .delta.down { color: #d64545; }
        .delta.flat { color: #999; }
        .kpi .vs { font-size: 8px; color: #aaa; margin-left: 4px; }

        .panel { background: #fff; border: 1px solid #ececec; border-radius: 10px; padding: 16px 18px 12px; margin-bottom: 26px; }
        .panel h2 { font-size: 11px; font-weight: 400; letter-spacing: .5px; text-transform: uppercase; color: #555; margin: 0 0 8px; }
        .nodata { text-align: center; color: #999; font-size: 12px; padding: 70px 0; }

        @media (max-width: 1000px) { .kpis { grid-template-columns: repeat(2, 1fr); } }
        @media (max-width: 520px)  { .kpis { grid-template-columns: 1fr; } }
    </style>
</head>
<body class="staff">

<%@ include file="/WEB-INF/jspf/staff_header.jspf" %>

        <h1 class="pagetitle">Sales Analytics</h1>

        <div class="kpis">
            <div class="kpi">
                <div class="lbl">Revenue (30d)</div>
                <div class="val">RM <%= money(stats.revenue) %></div>
                <%= delta(stats.revenue, stats.revenuePrev) %><span class="vs">vs prev 30d</span>
            </div>
            <div class="kpi">
                <div class="lbl">Orders (30d)</div>
                <div class="val"><%= stats.orders %></div>
                <%= delta(stats.orders, stats.ordersPrev) %><span class="vs">vs prev 30d</span>
            </div>
            <div class="kpi">
                <div class="lbl">Avg order value</div>
                <div class="val">RM <%= money(stats.avgOrder) %></div>
                <%= delta(stats.avgOrder, stats.avgOrderPrev) %><span class="vs">vs prev 30d</span>
            </div>
            <div class="kpi">
                <div class="lbl">Repeat Customers</div>
                <div class="val"><%= String.format(Locale.US, "%.0f", stats.repeatRate) %>%</div>
                <%= deltaPts(stats.repeatRate, stats.repeatRatePrev) %><span class="vs">vs prev 30d</span>
            </div>
        </div>

        <div class="panel">
            <h2>Revenue trend (last 14 days)</h2>
            <div id="trendChart"></div>
        </div>

        <div class="panel">
            <h2>Top selling product (this month)</h2>
            <div id="topChart"></div>
        </div>

<%@ include file="/WEB-INF/jspf/staff_footer.jspf" %>

<script>
(function () {
    var trendLabels = <%= Json.strings(stats.trendLabels) %>;
    var trendValues = <%= Json.numbers(stats.trendValues) %>;
    var topLabels   = <%= Json.strings(stats.topLabels) %>;
    var topValues   = <%= Json.numbers(stats.topValues) %>;

    function escHtml(s) {
        return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;')
                        .replace(/>/g, '&gt;').replace(/"/g, '&quot;');
    }

    function sum(arr) { return arr.reduce(function (a, b) { return a + b; }, 0); }

    // Had atas paksi y yang kemas (1, 2, 5, 10 darab kuasa 10)
    function niceMax(v) {
        if (v <= 0) return 100;
        var exp = Math.pow(10, Math.floor(Math.log(v) / Math.LN10));
        var f = v / exp;
        var nf = f <= 1 ? 1 : f <= 2 ? 2 : f <= 5 ? 5 : 10;
        return nf * exp;
    }

    function fmt(v) {
        if (v >= 1000) return (v / 1000).toFixed(v % 1000 === 0 ? 0 : 1) + 'k';
        return String(Math.round(v));
    }

    function grid(W, H, ml, mr, mt, mb, max) {
        var s = '';
        for (var i = 0; i <= 4; i++) {
            var y = mt + (H - mt - mb) * (1 - i / 4);
            s += '<line x1="' + ml + '" x2="' + (W - mr) + '" y1="' + y + '" y2="' + y + '" stroke="#e6e6e6" stroke-width="1"/>';
            s += '<text x="' + (ml - 8) + '" y="' + (y + 3) + '" text-anchor="end" font-size="10" fill="#888">' + fmt(max * i / 4) + '</text>';
        }
        return s;
    }

    function lineChart(el, labels, values) {
        if (sum(values) === 0) { el.innerHTML = '<div class="nodata">No sales in the last 14 days.</div>'; return; }

        var W = 720, H = 270, ml = 46, mr = 16, mt = 16, mb = 34, color = '#9b6b4d';
        var max = niceMax(Math.max.apply(null, values));
        var n = values.length, iw = W - ml - mr, ih = H - mt - mb;

        var pts = values.map(function (v, i) {
            return [ml + (n > 1 ? iw * i / (n - 1) : iw / 2), mt + ih * (1 - v / max)];
        });
        var path = pts.map(function (p, i) { return (i ? 'L' : 'M') + p[0].toFixed(1) + ' ' + p[1].toFixed(1); }).join(' ');
        var area = path + ' L' + pts[n - 1][0].toFixed(1) + ' ' + (mt + ih) + ' L' + pts[0][0].toFixed(1) + ' ' + (mt + ih) + ' Z';

        var s = '<svg viewBox="0 0 ' + W + ' ' + H + '" width="100%" role="img" aria-label="Revenue trend">';
        s += grid(W, H, ml, mr, mt, mb, max);
        s += '<path d="' + area + '" fill="' + color + '" fill-opacity=".12"/>';
        s += '<path d="' + path + '" fill="none" stroke="' + color + '" stroke-width="2" stroke-linejoin="round"/>';
        pts.forEach(function (p, i) {
            s += '<circle cx="' + p[0].toFixed(1) + '" cy="' + p[1].toFixed(1) + '" r="3.5" fill="' + color + '">'
               + '<title>' + escHtml(labels[i]) + ': RM ' + values[i].toFixed(2) + '</title></circle>';
        });
        labels.forEach(function (l, i) {
            if (i % 2 === (n - 1) % 2) {      // setiap dua label, dan label terakhir sentiasa ada
                s += '<text x="' + pts[i][0].toFixed(1) + '" y="' + (H - 10) + '" text-anchor="middle" font-size="10" fill="#888">' + escHtml(l) + '</text>';
            }
        });
        s += '</svg>';
        el.innerHTML = s;
    }

    function barChart(el, labels, values) {
        if (labels.length === 0) { el.innerHTML = '<div class="nodata">No sales this month.</div>'; return; }

        var W = 720, H = 270, ml = 46, mr = 16, mt = 16, mb = 44;
        var colors = ['#3a4236', '#4e6338', '#6a8559', '#8fa97b', '#a9bf9a', '#c1d8b0', '#7e9965', '#c9c1bd'];
        var max = niceMax(Math.max.apply(null, values));
        var n = values.length, iw = W - ml - mr, ih = H - mt - mb;
        var slot = iw / n, bw = Math.min(slot * 0.68, 64);

        var s = '<svg viewBox="0 0 ' + W + ' ' + H + '" width="100%" role="img" aria-label="Top selling products">';
        s += grid(W, H, ml, mr, mt, mb, max);
        values.forEach(function (v, i) {
            var h = ih * v / max;
            var x = ml + slot * i + (slot - bw) / 2;
            var y = mt + ih - h;
            s += '<rect x="' + x.toFixed(1) + '" y="' + y.toFixed(1) + '" width="' + bw.toFixed(1) + '" height="' + h.toFixed(1) + '" rx="3" fill="' + colors[i % colors.length] + '">'
               + '<title>' + escHtml(labels[i]) + ': ' + v + ' sold</title></rect>';
            var l = labels[i];
            if (l.length > 11) l = l.slice(0, 10) + '\u2026';
            s += '<text x="' + (x + bw / 2).toFixed(1) + '" y="' + (H - mb + 16) + '" text-anchor="middle" font-size="10" fill="#666">' + escHtml(l) + '</text>';
        });
        s += '</svg>';
        el.innerHTML = s;
    }

    lineChart(document.getElementById('trendChart'), trendLabels, trendValues);
    barChart(document.getElementById('topChart'), topLabels, topValues);
})();
</script>
<script src="js/logout.js?v=2"></script>
</body>
</html>