<%@ page contentType="text/html; charset=UTF-8" import="java.util.List,java.math.BigDecimal,model.CartItem,model.Product,model.Customer,model.Voucher,util.DeliveryRules" %>
<%!
    private String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&").replace("<", "<").replace(">", ">").replace("\"", "");
    }
    private String money(double v) { return String.format("%.2f", v); }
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
    if (items == null) {
        response.sendRedirect("CheckoutServlet");
        return;
    }

    double subtotal = (Double) request.getAttribute("subtotal");
    double discount = request.getAttribute("discount") != null ? (Double) request.getAttribute("discount") : 0.0;
    double total    = (Double) request.getAttribute("total");
    Customer cust   = (Customer) request.getAttribute("customer");
    boolean paid    = (Boolean) request.getAttribute("paid");
    String payMethod = (String) request.getAttribute("payMethod");

    Voucher appliedVoucher = (Voucher) request.getAttribute("appliedVoucher");
    @SuppressWarnings("unchecked")
    List<Voucher> availableVouchers = (List<Voucher>) request.getAttribute("availableVouchers");
    boolean isFirstOrder = request.getAttribute("isFirstOrder") != null && (Boolean) request.getAttribute("isFirstOrder");

    DeliveryRules.Delivery d = (DeliveryRules.Delivery) session.getAttribute("delivery");
    boolean confirmed = d != null;

    String flashError = (String) session.getAttribute("flashError");
    String flashOk    = (String) session.getAttribute("flashOk");
    session.removeAttribute("flashError");
    session.removeAttribute("flashOk");

    String address = confirmed ? d.address : (cust.getCustAddress() == null ? "" : cust.getCustAddress().trim());
    String shipMethod = confirmed ? d.method : "";
    String fee = confirmed ? "RM " + money(d.fee) : "-";

    String activePage = "cart";
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Payment - AH Florist</title>
    <link rel="stylesheet" href="css/cust.css">
    <style>
        body { padding-bottom: 100px; }
        .pay-grid { display: grid; grid-template-columns: minmax(0, 1.35fr) minmax(0, 1fr); gap: 18px; align-items: start; }
        .box { background: #fff; border-radius: 12px; box-shadow: 0 2px 8px rgba(0,0,0,.09); margin-bottom: 18px; overflow: hidden; }
        .pad { padding: 20px 24px; }
        .msg { padding: 10px 16px; border-radius: 10px; font-size: 13px; margin-bottom: 14px; background: #f7dcdc; color: #8a2222; }
        .msg.ok { background: #e5f0dc; color: #3b5a2a; }
        .addr-name { font-size: 14px; font-weight: 600; }
        .addr-name span { font-weight: 400; color: #888; margin-left: 6px; }
        textarea.addr { width: 100%; margin-top: 8px; border: 1px solid #d0d0d0; border-radius: 8px; padding: 9px 11px;
                        font-size: 13px; font-family: inherit; min-height: 74px; resize: vertical; }
        .line { display: flex; gap: 16px; padding: 18px 24px; }
        .thumb { width: 72px; height: 96px; background: #e4e4e4; flex-shrink: 0; }
        .thumb img { width: 100%; height: 100%; object-fit: cover; display: block; }
        .line .mid { flex: 1; font-size: 14px; }
        .line .pr { font-weight: 600; margin-top: 30px; }
        .line .q { font-size: 12px; color: #777; align-self: flex-end; }
        .sect { border-top: 1px solid #f3dde1; padding: 14px 24px; font-size: 12px; }
        .sect input[type=text] { width: 100%; border: none; border-bottom: 1px solid #ddd; padding: 6px 0; font-size: 12px; font-family: inherit; }
        .ship { display: flex; gap: 20px; margin: 8px 0; flex-wrap: wrap; }
        .note { color: #666; margin: 8px 0; min-height: 16px; }
        .est { background: #fde6d4; border: 1px solid #f0c9a8; border-radius: 8px; padding: 12px 14px; margin: 12px 0;
               display: grid; grid-template-columns: 120px 1fr; row-gap: 8px; align-items: center; color: #7a5a3a; }
        .est input { font-family: inherit; font-size: 12px; border: 1px solid #e0b896; border-radius: 6px; padding: 5px 8px; max-width: 100%; }
        h3.hd { font-size: 14px; font-weight: 500; margin: 0 0 14px; }
        .methods { display: flex; gap: 14px; }
        .method { flex: 1; background: #ececec; border: 2px solid transparent; border-radius: 8px; padding: 18px 14px; font-size: 12px; cursor: pointer; font-family: inherit; }
        .method.sel { border-color: #4a4f2a; background: #e4e6d8; }
        .panel { display: none; margin-top: 14px; border-top: 1px solid #f3dde1; padding-top: 14px; font-size: 13px; }
        .panel.show { display: block; }
        .qr { text-align: center; }
        .qr img { width: 200px; max-width: 100%; aspect-ratio: 1; object-fit: contain; border: 1px solid #ddd; border-radius: 8px; }
        .field { margin-bottom: 10px; text-align: left; }
        .field label { display: block; font-size: 12px; color: #666; margin-bottom: 4px; }
        .field input { width: 100%; border: 1px solid #d0d0d0; border-radius: 8px; padding: 10px 12px; font-size: 13px; font-family: inherit; }
        .two { display: flex; gap: 10px; }
        .two .field { flex: 1; }
        .hint { font-size: 11px; color: #999; margin-bottom: 10px; }
        .paybtn { background: #4a4f2a; color: #fff; border: none; border-radius: 6px; padding: 11px 24px; font-size: 12px; cursor: pointer; }
        .paybtn:disabled { opacity: .5; cursor: not-allowed; }
        .payerr { color: #a33; font-size: 12px; margin-top: 8px; min-height: 14px; }
        .paidbox { background: #e5f0dc; color: #3b5a2a; border-radius: 8px; padding: 12px 16px; font-size: 13px; }

        /* Bahagian Voucher */
        .v-row { display: flex; gap: 8px; }
        .v-row input[type=text] { flex: 1; border: 1px solid #d0d0d0; border-radius: 8px; padding: 9px 12px; font-size: 13px; font-family: inherit; text-transform: uppercase; min-width: 0; }
        .v-applied { display: flex; justify-content: space-between; align-items: center; background: #e5f0dc; color: #3b5a2a; border-radius: 8px; padding: 10px 12px; font-size: 13px; }
        .v-rm { background: none; border: none; color: #8a2222; font-size: 12px; font-weight: 600; cursor: pointer; text-decoration: underline; }
        .v-first { font-size: 12px; color: #6b5a2a; background: #fdf6e3; border: 1px solid #f0dfb4; border-radius: 8px; padding: 8px 12px; margin-top: 10px; }
        .v-list { margin-top: 12px; display: flex; flex-direction: column; gap: 8px; }
        .v-chip { display: flex; justify-content: space-between; align-items: center; gap: 10px; border: 1px dashed #c9c7a8; background: #fafaf6; border-radius: 8px; padding: 8px 12px; font-size: 12px; }
        .v-chip b { color: #3f4228; letter-spacing: .3px; }
        .v-chip small { color: #666; display: block; margin-top: 2px; }
        .v-use { background: #fff; border: 1px solid #4a4f2a; color: #4a4f2a; border-radius: 6px; padding: 5px 12px; font-size: 11px; font-weight: 600; cursor: pointer; }
        .v-use:hover { background: #4a4f2a; color: #fff; }

        .sum { display: grid; grid-template-columns: 1fr auto; row-gap: 12px; font-size: 13px; }
        .sum .disc { color: #2b6a30; font-weight: 500; }
        .sum .tot { border-top: 1px solid #f3dde1; padding-top: 10px; font-weight: 600; }
        .bar { position: fixed; left: 0; right: 0; bottom: 0; background: #fff; border-top: 1px solid #f3c9d0; padding: 14px var(--pad-x); }
        .bar-in { display: flex; justify-content: flex-end; align-items: center; gap: 22px; }
        .checkout { background: #3d3d2f; color: #fff; border: none; border-radius: 6px; padding: 12px 30px; font-size: 12px; cursor: pointer; }
        .checkout:disabled { opacity: .4; cursor: not-allowed; }
        .loading { position: fixed; inset: 0; z-index: 999; background: rgba(254,231,236,.95); display: none;
                   flex-direction: column; align-items: center; justify-content: center; text-align: center; padding: 20px; }
        .loading.show { display: flex; }
        .spinner { width: 54px; height: 54px; border: 5px solid #f3c9d0; border-top-color: #4a4f2a; border-radius: 50%; animation: spin .9s linear infinite; }
        @keyframes spin { to { transform: rotate(360deg); } }
        @media (max-width: 900px) { .pay-grid { grid-template-columns: 1fr; gap: 0; } }
        @media (max-width: 600px) {
            .pad { padding: 16px; }
            .line, .sect { padding: 12px 16px; }
            .est { grid-template-columns: 1fr; }
            .methods { flex-direction: column; }
        }
    </style>
</head>
<body class="cust">

<%@ include file="/WEB-INF/jspf/cust_header.jspf" %>

<form id="placeForm" action="CheckoutServlet" method="post">
    <input type="hidden" name="action" value="place">
</form>

<div class="cust-main">
    <a class="back" href="CartServlet" title="Back to cart">←</a>
    <% if (flashOk != null)    { %><div class="msg ok"><%= esc(flashOk) %></div><% } %>
    <% if (flashError != null) { %><div class="msg"><%= esc(flashError) %></div><% } %>

    <div class="pay-grid">
        <div>
            <div class="box">
                <% for (CartItem ci : items) {
                       Product p = ci.getProduct();
                       String img = p.getProdImage(); %>
                    <div class="line">
                        <div class="thumb">
                            <% if (img != null && !img.trim().isEmpty()) { %>
                                <img src="images/products/<%= esc(img) %>" alt="<%= esc(p.getProdName()) %>">
                            <% } %>
                        </div>
                        <div class="mid">
                            <div><%= esc(p.getProdName()) %></div>
                            <div class="pr">RM <%= money(p.getProdPrice()) %></div>
                        </div>
                        <div class="q">x<%= ci.getQuantity() %></div>
                    </div>
                <% } %>
            </div>

            <form class="box" id="shipForm" action="CheckoutServlet" method="post">
                <input type="hidden" name="action" value="delivery">
                <div class="pad">
                    <div class="addr-name"><%= esc(cust.getCustName()) %> <span><%= esc(cust.getCustNumHP()) %></span></div>
                    <div class="ship">
                        <label><input type="radio" name="shipMethod" value="delivery" required <%= "delivery".equals(shipMethod) ? "checked" : "" %>> Delivery (Melaka only)</label>
                        <label><input type="radio" name="shipMethod" value="post" <%= "post".equals(shipMethod) ? "checked" : "" %>> Post (RM 30)</label>
                    </div>
                    <textarea class="addr" id="address" name="address" maxlength="255" required
                              placeholder="Full address with postcode"><%= esc(address) %></textarea>
                    <div class="note" id="note"></div>

                    <div class="est">
                        <label for="reqDate">Date</label>
                        <div><input type="date" id="reqDate" name="reqDate" required value="<%= confirmed ? d.date.toString() : "" %>"></div>
                        <label for="reqTime" class="timeRow">Delivery time</label>
                        <div class="timeRow"><input type="time" id="reqTime" name="reqTime" value="<%= confirmed ? d.time : "" %>"></div>
                    </div>
                    <button type="submit" class="paybtn">Confirm delivery details</button>
                </div>
                <div class="sect">
                    <label for="message">Message for Seller</label>
                    <input type="text" id="message" name="message" maxlength="255" placeholder="Please leave a message"
                           value="<%= confirmed ? esc(d.message) : "" %>">
                </div>
            </form>
        </div>

        <div>
            <!-- Kotak Voucher -->
            <div class="box pad">
                <h3 class="hd">Voucher</h3>
                <% if (appliedVoucher != null) { %>
                    <div class="v-applied">
                        <span>✓ <b><%= esc(appliedVoucher.getCode()) %></b> applied (-RM <%= money(discount) %>)</span>
                        <form action="CheckoutServlet" method="post" style="margin:0">
                            <input type="hidden" name="action" value="removeVoucher">
                            <button type="submit" class="v-rm">Remove</button>
                        </form>
                    </div>
                <% } else { %>
                    <form action="CheckoutServlet" method="post" class="v-row">
                        <input type="hidden" name="action" value="applyVoucher">
                        <input type="text" name="voucherCode" maxlength="30" placeholder="Enter voucher code" required>
                        <button type="submit" class="paybtn">Apply</button>
                    </form>

                    <% if (isFirstOrder) { %>
                        <div class="v-first">First-time shopper? Apply <b>WELCOME5</b> for RM5 OFF!</div>
                    <% } %>

                    <% if (availableVouchers != null && !availableVouchers.isEmpty()) { %>
                        <div class="v-list">
                            <% for (Voucher v : availableVouchers) {
                                   String discLbl = "PERCENT".equalsIgnoreCase(v.getDiscountType())
                                           ? v.getDiscountValue().stripTrailingZeros().toPlainString() + "% OFF"
                                           : String.format("RM %.2f OFF", v.getDiscountValue());
                                   BigDecimal minS = v.getMinSpend() != null ? v.getMinSpend() : BigDecimal.ZERO;
                                   String minLbl = minS.compareTo(BigDecimal.ZERO) > 0
                                           ? String.format("Min. spend RM %.2f", minS) : "No min. spend";
                            %>
                                <div class="v-chip">
                                    <div>
                                        <b><%= esc(v.getCode()) %></b> · <%= esc(discLbl) %>
                                        <small><%= esc(minLbl) %></small>
                                    </div>
                                    <form action="CheckoutServlet" method="post" style="margin:0">
                                        <input type="hidden" name="action" value="applyVoucher">
                                        <input type="hidden" name="voucherCode" value="<%= esc(v.getCode()) %>">
                                        <button type="submit" class="v-use">Use</button>
                                    </form>
                                </div>
                            <% } %>
                        </div>
                    <% } %>
                <% } %>
            </div>

            <div class="box pad">
                <h3 class="hd">Payment Methods</h3>
                <div class="note" id="needConfirm" <%= confirmed ? "hidden" : "" %>>Confirm your delivery details before paying.</div>

                <div id="payArea" <%= (!confirmed || paid) ? "hidden" : "" %>>
                    <div class="methods">
                        <button type="button" class="method" id="mQR"><b>DuitNow</b> QR</button>
                        <button type="button" class="method" id="mCard"><b>VISA</b> Card</button>
                    </div>

                    <div class="panel" id="pQR">
                        <div class="qr">
                            <img src="images/qr.jpeg" alt="DuitNow QR">
                            <p>Scan the QR code and pay RM <%= money(total) %>, then enter the reference from your receipt.</p>
                            <div class="field">
                                <label for="qrRef">Payment reference (6 to 30 letters or numbers)</label>
                                <input type="text" id="qrRef" maxlength="30" autocomplete="off">
                            </div>
                            <button type="button" class="paybtn" id="payQR" disabled>I have paid RM <%= money(total) %></button>
                        </div>
                        <div class="payerr" id="errQR"></div>
                    </div>

                    <div class="panel" id="pCard">
                        <div class="field"><label for="cNum">Card Number</label>
                            <input type="text" id="cNum" inputmode="numeric" autocomplete="off" maxlength="23"></div>
                        <div class="field"><label for="cName">Name on Card</label>
                            <input type="text" id="cName" autocomplete="off" maxlength="60"></div>
                        <div class="two">
                            <div class="field"><label for="cExp">Expiry (MM/YY)</label>
                                <input type="text" id="cExp" inputmode="numeric" autocomplete="off" maxlength="5"></div>
                            <div class="field"><label for="cCvv">CVV</label>
                                <input type="password" id="cCvv" inputmode="numeric" autocomplete="off" maxlength="4"></div>
                        </div>
                        <button type="button" class="paybtn" id="payCard">Pay RM <%= money(total) %></button>
                        <div class="payerr" id="errCard"></div>
                    </div>
                </div>

                <div class="paidbox" id="paidBox" <%= paid ? "" : "hidden" %>>
                    ✓ Payment recorded (<span id="paidMethod"><%= paid ? esc(payMethod) : "" %></span>).
                    Please press Check Out to confirm your order.
                </div>
            </div>

            <div class="box pad">
                <h3 class="hd">Payment Details</h3>
                <div class="sum">
                    <div>Item Subtotal</div><div>RM <%= money(subtotal) %></div>
                    <% if (discount > 0 && appliedVoucher != null) { %>
                        <div class="disc">Voucher Discount (<%= esc(appliedVoucher.getCode()) %>)</div>
                        <div class="disc">-RM <%= money(discount) %></div>
                    <% } %>
                    <div>Delivery Subtotal (excl. sst)<%= confirmed && d.area != null ? " - " + d.area : "" %></div><div><%= fee %></div>
                    <div class="tot">Total (<%= items.size() %>) Item(s)</div><div class="tot">RM <%= money(total) %></div>
                </div>
            </div>
        </div>
    </div>
</div>

<div class="bar">
    <div class="bar-in">
        <div>RM <%= money(total) %></div>
        <button type="submit" form="placeForm" class="checkout" id="coBtn" <%= paid ? "" : "disabled" %>>Check Out (<%= items.size() %>)</button>
    </div>
</div>

<div class="loading" id="loading" role="status">
    <div class="spinner"></div>
    <h2>Processing your payment...</h2>
    <p>Please do not close or refresh this page.</p>
</div>

<script>
    function $(id) { return document.getElementById(id); }
    var TODAY = '<%= request.getAttribute("today") %>';
    var EARLIEST = '<%= request.getAttribute("earliest") %>';   // yyyy-MM-ddTHH:mm

    function addDays(s, n) {
        var dt = new Date(s + 'T00:00:00Z');
        dt.setUTCDate(dt.getUTCDate() + n);
        return dt.toISOString().slice(0, 10);
    }

    // ----- Had tarikh, masa dan nota caj ikut pilihan + alamat -----
    function updateShip(source) {
        var checked = document.querySelector('input[name=shipMethod]:checked');
        var method = checked ? checked.value : '';
        var found = $('address').value.match(/\b\d{5}\b/g);
        var pc = found ? Number(found[found.length - 1]) : 0;
        var date = $('reqDate'), time = $('reqTime'), note = '', min = '', max = '';

        document.querySelectorAll('.timeRow').forEach(function (el) { el.style.display = method === 'post' ? 'none' : ''; });
        time.required = method === 'delivery';
        time.disabled = method === 'post';

        if (method === 'delivery') {
            min = EARLIEST.slice(0, 10);
            max = addDays(TODAY, 14);
            if (pc && (pc < 75000 || pc > 78999)) note = 'Delivery is only available in Melaka. Please choose Post.';
            else if (pc) note = (pc >= 77000 || pc === 76100) ? 'Jasin / Alor Gajah: RM 25' : 'Melaka Tengah: RM 15';
            else note = 'Include your postcode. Order before 7 PM for same-day delivery.';
        } else if (method === 'post') {
            var east = (pc >= 87000 && pc <= 91999) || (pc >= 93000 && pc <= 98999);
            min = addDays(TODAY, east ? 8 : 5);
            max = addDays(min, 14);
            note = 'Post: RM 30. Earliest date is ' + (east ? '8' : '5') + ' days from today.';
        }

        date.min = min;
        date.max = max;
        if (source !== 'reqDate' && min && (!date.value || date.value < min || date.value > max)) date.value = min;

        time.min = (date.value === EARLIEST.slice(0, 10)) ? EARLIEST.slice(11, 16) : '10:00';
        time.max = '22:00';
        if (source !== 'reqTime' && method === 'delivery'
                && (!time.value || time.value < time.min || time.value > time.max)) {
            time.value = time.min;
        }
        $('note').textContent = note;
    }

    // Kalau pelanggan ubah maklumat, kena confirm semula sebelum bayar
    function changed(e) {
        updateShip(e.target.id);
        if (e.target.id === 'message' && !<%= confirmed %>) return;
        $('payArea').hidden = true;
        $('paidBox').hidden = true;
        $('coBtn').disabled = true;
        $('needConfirm').hidden = false;
    }
    $('shipForm').addEventListener('input', changed);
    updateShip();

    // ----- Bayaran -----
    function selectMethod(m) {
        $('mQR').classList.toggle('sel', m === 'qr');
        $('mCard').classList.toggle('sel', m === 'card');
        $('pQR').classList.toggle('show', m === 'qr');
        $('pCard').classList.toggle('show', m === 'card');
    }
    $('mQR').addEventListener('click', function () { selectMethod('qr'); });
    $('mCard').addEventListener('click', function () { selectMethod('card'); });

    $('cNum').addEventListener('input', function () {
        this.value = this.value.replace(/\D/g, '').slice(0, 19).replace(/(.{4})/g, '$1 ').trim();
    });
    $('cExp').addEventListener('input', function () {
        var v = this.value.replace(/\D/g, '').slice(0, 4);
        this.value = v.length > 2 ? v.slice(0, 2) + '/' + v.slice(2) : v;
    });

    function postPayment(params) {
        return fetch('PaymentServlet', {
            method: 'POST',
            headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
            body: new URLSearchParams(params).toString()
        }).then(function (r) { return r.text(); });
    }

    $('qrRef').addEventListener('input', function () {
        var ok = /^[A-Za-z0-9_-]{6,30}$/.test(this.value.trim());
        $('payQR').disabled = !ok;
        $('errQR').textContent = (ok || !this.value) ? '' : 'The payment reference must be 6 to 30 letters or numbers.';
    });

    function stopLoading(message) {
        $('loading').classList.remove('show');
        $('errQR').textContent = message;
        $('payQR').disabled = false;
    }

    $('payQR').addEventListener('click', function () {
        var started = Date.now();
        this.disabled = true;
        $('loading').classList.add('show');
        postPayment({ method: 'qr', reference: $('qrRef').value.trim().toUpperCase() })
            .then(function (t) {
                if (t.indexOf('OK') !== 0) { stopLoading(t.replace(/^ERR:\s*/, '')); return; }
                setTimeout(function () { $('placeForm').submit(); }, Math.max(0, 2500 - (Date.now() - started)));
            })
            .catch(function () { stopLoading('Connection failed. Please try again.'); });
    });

    $('payCard').addEventListener('click', function () {
        var btn = this;
        btn.disabled = true;
        $('errCard').textContent = '';
        postPayment({ method: 'card', cardNumber: $('cNum').value, cardName: $('cName').value,
                      expiry: $('cExp').value, cvv: $('cCvv').value })
            .then(function (t) {
                if (t.indexOf('OK') !== 0) {
                    $('errCard').textContent = t.replace(/^ERR:\s*/, '');
                    btn.disabled = false;
                    return;
                }
                $('payArea').hidden = true;
                $('paidMethod').textContent = 'card';
                $('paidBox').hidden = false;
                $('coBtn').disabled = false;
                ['cNum', 'cName', 'cExp', 'cCvv'].forEach(function (id) { $(id).value = ''; });
            })
            .catch(function () {
                $('errCard').textContent = 'Connection failed. Please try again.';
                btn.disabled = false;
            });
    });
</script>
</body>
</html>