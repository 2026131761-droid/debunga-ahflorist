<%@ page contentType="text/html; charset=UTF-8"
    import="java.util.List, java.math.BigDecimal, java.time.LocalDate, java.time.format.DateTimeFormatter, model.Voucher" %>
<%
    response.setHeader("Cache-Control", "no-store, no-cache, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);

    // Hanya admin sahaja (userRole = "staff" dan subRole = "admin") dibenarkan
    String role = (String) session.getAttribute("userRole");
    String subRole = (String) session.getAttribute("subRole");
    boolean isAdmin = "staff".equalsIgnoreCase(role) && "admin".equalsIgnoreCase(subRole);

    if (!isAdmin) {
        if (role == null || role.trim().isEmpty()) {
            response.sendRedirect("staff_login.jsp");
        } else {
            response.sendRedirect("staff_dashboard.jsp");
        }
        return;
    }

    @SuppressWarnings("unchecked")
    List<Voucher> vouchers = (List<Voucher>) request.getAttribute("vouchers");
    if (vouchers == null) {
        response.sendRedirect("VoucherMgmtServlet");
        return;
    }

    int activeCount   = request.getAttribute("activeCount")   != null ? (Integer) request.getAttribute("activeCount")   : 0;
    int inactiveCount = request.getAttribute("inactiveCount") != null ? (Integer) request.getAttribute("inactiveCount") : 0;
    int expiredCount  = request.getAttribute("expiredCount")  != null ? (Integer) request.getAttribute("expiredCount")  : 0;

    Voucher editV = (Voucher) request.getAttribute("editVoucher");
    boolean isEdit = (editV != null);

    String vOk  = (String) request.getAttribute("vOk");
    String vErr = (String) request.getAttribute("vErr");

    LocalDate today = LocalDate.now();
    DateTimeFormatter fmt = DateTimeFormatter.ofPattern("dd MMM yyyy");

    String activePage = "vouchers";
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Voucher Management - AH Florist</title>
    <link rel="stylesheet" href="css/staff.css">
    <style>
        .v-page { padding: 4px 0 36px; min-width: 0; }
        .v-title { font-size: 20px; font-weight: 500; color: #7a7640; letter-spacing: .5px; margin: 0 0 18px; }

        .v-msg { padding: 10px 14px; border-radius: 10px; font-size: 13px; margin-bottom: 16px; }
        .v-msg.ok  { background: #e5f0dc; color: #3b5a2a; border: 1px solid #c5dcb4; }
        .v-msg.err { background: #f7dcdc; color: #8a2222; border: 1px solid #e6b8b8; }

        /* 3 Kad Ringkasan Atas */
        .v-stats { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 18px; margin-bottom: 20px; }
        .v-stat { background: #fff; border: 1px solid #dcd6a8; border-radius: 14px; padding: 18px 22px; }
        .v-stat .lbl { font-size: 12px; color: #6b6b3a; margin-bottom: 6px; }
        .v-stat .num { font-size: 28px; font-weight: 600; color: #1f2b22; line-height: 1.1; }

        /* Kad Borang Add/Edit */
        .v-card { background: #fff; border: 1px solid #dcd6a8; border-radius: 14px; padding: 22px 24px; margin-bottom: 22px; }
        .v-grid { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 16px 20px; align-items: end; }
        .v-field label { display: block; font-size: 11px; color: #6b6b3a; margin-bottom: 6px; letter-spacing: .2px; }
        .v-field input[type="text"],
        .v-field input[type="number"],
        .v-field input[type="date"],
        .v-field select {
            width: 100%; border: 1px solid #d5d5d5; border-radius: 8px; padding: 10px 12px;
            font-size: 13px; font-family: inherit; color: #333; background: #fff; box-sizing: border-box;
        }
        .v-field input:focus, .v-field select:focus { outline: 2px solid #8b8756; border-color: #8b8756; }

        .v-check-wrap { display: flex; align-items: center; gap: 8px; height: 39px; }
        .v-check-wrap input[type="checkbox"] { width: 16px; height: 16px; accent-color: #1c3128; cursor: pointer; }
        .v-check-wrap label { margin: 0; font-size: 13px; color: #333; cursor: pointer; }

        .v-form-actions { display: flex; justify-content: flex-end; align-items: center; gap: 10px; margin-top: 16px; }
        .v-btn-main {
            background: #1c3128; color: #fff; border: none; border-radius: 8px;
            padding: 11px 32px; font-size: 12px; font-weight: 600; letter-spacing: .6px;
            cursor: pointer; text-transform: uppercase; min-width: 220px;
        }
        .v-btn-main:hover { background: #13221c; }
        .v-btn-cancel {
            background: #f3f3f0; color: #555; border: 1px solid #d5d5d5; border-radius: 8px;
            padding: 10px 18px; font-size: 12px; text-decoration: none; cursor: pointer;
        }

        /* Jadual Senarai Voucher */
        .v-table-wrap { overflow-x: auto; }
        table.v-table { width: 100%; border-collapse: collapse; font-size: 13px; }
        table.v-table th {
            text-align: left; font-size: 11px; font-weight: 600; color: #444;
            padding: 12px 10px; border-bottom: 1px solid #e6e4d5;
        }
        table.v-table td { padding: 14px 10px; border-bottom: 1px solid #f0efe6; color: #333; vertical-align: middle; }
        table.v-table tr:last-child td { border-bottom: none; }
        .v-code { font-weight: 700; color: #1f2b22; letter-spacing: .3px; }

        .v-badge { display: inline-block; padding: 4px 12px; border-radius: 999px; font-size: 11px; font-weight: 600; }
        .v-badge.active   { background: #dff2e1; color: #2b6a30; }
        .v-badge.inactive { background: #ecece8; color: #666; }
        .v-badge.expired  { background: #f8dfdf; color: #9a2b2b; }

        .v-actions { display: flex; gap: 8px; align-items: center; }
        .v-act-btn {
            background: #fff; border: 1px solid #d0d0d0; border-radius: 6px;
            padding: 6px 14px; font-size: 12px; color: #333; text-decoration: none; cursor: pointer;
        }
        .v-act-btn:hover { background: #f5f5f0; border-color: #8b8756; }
        .v-act-btn.del:hover { background: #fdf0f0; border-color: #c96; color: #8a2222; }

        @media (max-width: 900px) {
            .v-stats { grid-template-columns: 1fr; }
            .v-grid { grid-template-columns: 1fr; }
            .v-btn-main { width: 100%; }
        }
    </style>
</head>
<body class="staff">

<%@ include file="/WEB-INF/jspf/staff_header.jspf" %>

        <div class="v-page">
            <h1 class="v-title">VOUCHER MANAGEMENT</h1>

            <% if (vOk != null)  { %><div class="v-msg ok"><%= esc(vOk) %></div><% } %>
            <% if (vErr != null) { %><div class="v-msg err"><%= esc(vErr) %></div><% } %>

            <!-- 3 Kad Ringkasan Atas -->
            <div class="v-stats">
                <div class="v-stat">
                    <div class="lbl">Active Vouchers</div>
                    <div class="num"><%= activeCount %></div>
                </div>
                <div class="v-stat">
                    <div class="lbl">Inactive</div>
                    <div class="num"><%= inactiveCount %></div>
                </div>
                <div class="v-stat">
                    <div class="lbl">Expired</div>
                    <div class="num"><%= expiredCount %></div>
                </div>
            </div>

            <!-- Borang Tambah / Edit Voucher -->
            <div class="v-card">
                <form action="VoucherMgmtServlet" method="post">
                    <input type="hidden" name="action" value="<%= isEdit ? "update" : "add" %>">
                    <% if (isEdit) { %>
                        <input type="hidden" name="voucherId" value="<%= editV.getVoucherId() %>">
                    <% } %>

                    <div class="v-grid">
                        <div class="v-field">
                            <label for="code">Voucher code</label>
                            <input type="text" id="code" name="code" maxlength="30" placeholder="RAYA10"
                                   value="<%= isEdit ? esc(editV.getCode()) : "" %>" required
                                   style="text-transform:uppercase">
                        </div>

                        <div class="v-field">
                            <label for="discountType">Discount type</label>
                            <select id="discountType" name="discountType">
                                <option value="FIXED"   <%= (isEdit && "FIXED".equalsIgnoreCase(editV.getDiscountType()))   ? "selected" : "" %>>FIXED (RM)</option>
                                <option value="PERCENT" <%= (isEdit && "PERCENT".equalsIgnoreCase(editV.getDiscountType())) ? "selected" : "" %>>PERCENT (%)</option>
                            </select>
                        </div>

                        <div class="v-field">
                            <label for="discountValue">Discount value</label>
                            <input type="number" id="discountValue" name="discountValue" step="0.01" min="0.01" placeholder="10"
                                   value="<%= isEdit && editV.getDiscountValue() != null ? editV.getDiscountValue().toPlainString() : "" %>" required>
                        </div>

                        <div class="v-field">
                            <label for="minSpend">Min. spend (RM)</label>
                            <input type="number" id="minSpend" name="minSpend" step="0.01" min="0" placeholder="50"
                                   value="<%= isEdit && editV.getMinSpend() != null ? editV.getMinSpend().toPlainString() : "0" %>">
                        </div>

                        <div class="v-field">
                            <label for="expiryDate">Expiry date</label>
                            <input type="date" id="expiryDate" name="expiryDate"
                                   value="<%= (isEdit && editV.getExpiryDate() != null) ? editV.getExpiryDate().toString() : "" %>">
                        </div>

                        <div class="v-field">
                            <label>Active</label>
                            <div class="v-check-wrap">
                                <input type="checkbox" id="active" name="active" <%= (!isEdit || editV.isActive()) ? "checked" : "" %>>
                                <label for="active">Enable this voucher</label>
                            </div>
                        </div>
                    </div>

                    <div class="v-form-actions">
                        <% if (isEdit) { %>
                            <a href="VoucherMgmtServlet" class="v-btn-cancel">Cancel</a>
                            <button type="submit" class="v-btn-main">SAVE CHANGES</button>
                        <% } else { %>
                            <button type="submit" class="v-btn-main">+ ADD VOUCHER</button>
                        <% } %>
                    </div>
                </form>
            </div>

            <!-- Jadual Senarai Voucher -->
            <div class="v-card v-table-wrap">
                <table class="v-table">
                    <thead>
                        <tr>
                            <th>Code</th>
                            <th>Type</th>
                            <th>Discount</th>
                            <th>Min. spend</th>
                            <th>Expiry</th>
                            <th>Status</th>
                            <th>Action</th>
                        </tr>
                    </thead>
                    <tbody>
                        <% if (vouchers.isEmpty()) { %>
                            <tr>
                                <td colspan="7" style="text-align:center;color:#888;padding:26px;">No vouchers found. Add one above.</td>
                            </tr>
                        <% } else {
                            for (Voucher v : vouchers) {
                                boolean isExpired = (v.getExpiryDate() != null && v.getExpiryDate().toLocalDate().isBefore(today));
                                String statusLabel = isExpired ? "Expired" : (v.isActive() ? "Active" : "Inactive");
                                String statusClass = isExpired ? "expired" : (v.isActive() ? "active" : "inactive");

                                BigDecimal discVal = v.getDiscountValue() != null ? v.getDiscountValue() : BigDecimal.ZERO;
                                String discType = v.getDiscountType() != null ? v.getDiscountType() : "FIXED";
                                String discText = "PERCENT".equalsIgnoreCase(discType)
                                        ? discVal.stripTrailingZeros().toPlainString() + "%"
                                        : String.format("RM %.2f", discVal);

                                BigDecimal minS = v.getMinSpend() != null ? v.getMinSpend() : BigDecimal.ZERO;
                                String expiryText = v.getExpiryDate() != null ? v.getExpiryDate().toLocalDate().format(fmt) : "No expiry";
                        %>
                            <tr>
                                <td class="v-code"><%= esc(v.getCode()) %></td>
                                <td><%= esc(discType) %></td>
                                <td><%= esc(discText) %></td>
                                <td><%= String.format("RM %.2f", minS) %></td>
                                <td><%= esc(expiryText) %></td>
                                <td><span class="v-badge <%= statusClass %>"><%= statusLabel %></span></td>
                                <td>
                                    <div class="v-actions">
                                        <a href="VoucherMgmtServlet?editId=<%= v.getVoucherId() %>" class="v-act-btn">Edit</a>
                                        <form action="VoucherMgmtServlet" method="post" style="margin:0"
                                              data-code="<%= esc(v.getCode()) %>"
                                              onsubmit="return confirm('Delete voucher ' + this.dataset.code + '?');">
                                            <input type="hidden" name="action" value="delete">
                                            <input type="hidden" name="voucherId" value="<%= v.getVoucherId() %>">
                                            <button type="submit" class="v-act-btn del">Delete</button>
                                        </form>
                                    </div>
                                </td>
                            </tr>
                        <%  }
                           } %>
                    </tbody>
                </table>
            </div>
        </div>
    </div>
</div>

</body>
</html>