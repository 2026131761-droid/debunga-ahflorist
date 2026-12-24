<%@ page contentType="text/html; charset=UTF-8"
         import="java.util.List, java.net.URLEncoder, model.Staff" %>
<%!
    private String dash(String s) {
        return (s == null || s.trim().isEmpty()) ? "-" : s;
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
    if (!"admin".equals(session.getAttribute("subRole"))) {      // admins only
        response.sendRedirect("StaffDashboardServlet");
        return;
    }

    @SuppressWarnings("unchecked")
    List<Staff> rows = (List<Staff>) request.getAttribute("rows");
    @SuppressWarnings("unchecked")
    List<Staff> choices = (List<Staff>) request.getAttribute("choices");
    if (rows == null || choices == null) {           // opened directly, not through StaffMgmtServlet
        response.sendRedirect("StaffMgmtServlet");
        return;
    }

    String status = (String) request.getAttribute("status");
    String q      = (String) request.getAttribute("q");
    int pageNo    = (Integer) request.getAttribute("page");
    int pages     = (Integer) request.getAttribute("pages");
    int total     = (Integer) request.getAttribute("total");
    int size      = (Integer) request.getAttribute("pageSize");

    String flashOk  = (String) session.getAttribute("flashOk");
    String flashErr = (String) session.getAttribute("flashErr");
    session.removeAttribute("flashOk");
    session.removeAttribute("flashErr");

    String qParam = URLEncoder.encode(q, "UTF-8");

    String activePage = "staff";                     // used by the sidebar
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Staff Management - AH Florist</title>
    <link rel="stylesheet" href="css/staff.css">
    <style>
        .btn-addstaff { margin-left: auto; background: #3d3d2f; color: #fff; border: none; border-radius: 8px;
                        padding: 9px 20px; font-size: var(--fs-body); cursor: pointer; letter-spacing: .3px; }
        .btn-addstaff:hover { background: #4a4f2a; }

        .tablebox table { min-width: 820px; }
        .tablebox thead th { text-transform: uppercase; letter-spacing: .3px; }
        .tablebox tbody tr.inactive td { color: #999; }
        th.c, td.c { text-align: center; }

        .tag { display: inline-block; font-size: var(--fs-small); padding: 3px 10px; border-radius: 10px; }
        .tag.admin    { background: #cfe3bf; color: #3b5a2a; }
        .tag.staff    { background: #e6e9e0; color: #5a5a2a; }
        .tag.active   { background: #c5d19a; color: #4a5a2a; }
        .tag.inactive { background: #e5e5e5; color: #888; }

        .btn { font-size: var(--fs-small); padding: 5px 14px; border-radius: 12px; border: none; cursor: pointer; font-family: inherit; }
        .btn-edit { background: #3d3d2f; color: #fff; }
        .btn-edit:hover { background: #4a4f2a; }

        .pwrow { display: flex; gap: 8px; }
        .pwrow input { flex: 1; }
        .pwrow button { border: 1px solid #c9cfb4; background: #e6e9e0; color: #4a4f2a; border-radius: 8px; padding: 0 14px; font-size: var(--fs-body); cursor: pointer; }
    </style>
</head>
<body class="staff">

<%@ include file="/WEB-INF/jspf/staff_header.jspf" %>

        <h1 class="pagetitle">Staff Management</h1>

        <div class="tabs">
            <a class="tab <%= "all".equals(status) ? "active" : "" %>"      href="StaffMgmtServlet?status=all&q=<%= qParam %>">All</a>
            <a class="tab <%= "active".equals(status) ? "active" : "" %>"   href="StaffMgmtServlet?status=active&q=<%= qParam %>">Active</a>
            <a class="tab <%= "inactive".equals(status) ? "active" : "" %>" href="StaffMgmtServlet?status=inactive&q=<%= qParam %>">Inactive</a>

            <button type="button" class="btn-addstaff" id="btnAdd">+ Add Staff</button>
        </div>

        <% if (flashOk != null)  { %><div class="msg ok"><%= esc(flashOk) %></div><% } %>
        <% if (flashErr != null) { %><div class="msg err"><%= esc(flashErr) %></div><% } %>

        <div id="results">
        <% if (!q.isEmpty()) { %>
            <div style="font-size:12px;color:#666;margin-bottom:10px">
                <%= total %> result<%= total == 1 ? "" : "s" %> for "<%= esc(q) %>"
                <a class="clear" href="StaffMgmtServlet?status=<%= status %>">Clear search</a>
            </div>
        <% } %>

        <div class="tablebox">
            <table>
                <thead>
                    <tr>
                        <th>ID</th>
                        <th>Name</th>
                        <th>Email</th>
                        <th>Phone</th>
                        <th class="c">Role</th>
                        <th>Supervisor</th>
                        <th class="c">Status</th>
                        <th class="c">Action</th>
                    </tr>
                </thead>
                <tbody>
                <% for (Staff s : rows) {
                       boolean isAdmin = "admin".equals(s.getStaffRole());
                       boolean isInactive = "Inactive".equals(s.getStaffStatus()); %>
                    <tr class="<%= isInactive ? "inactive" : "" %>">
                        <td><%= esc(s.getStaffID()) %></td>
                        <td><%= esc(s.getStaffName()) %></td>
                        <td><%= esc(dash(s.getStaffEmail())) %></td>
                        <td><%= esc(dash(s.getStaffNumHP())) %></td>
                        <td class="c"><span class="tag <%= isAdmin ? "admin" : "staff" %>"><%= isAdmin ? "Admin" : "Staff" %></span></td>
                        <td><%= s.getSupID() == null ? "-" : esc(s.getSupName()) + " (" + esc(s.getSupID()) + ")" %></td>
                        <td class="c"><span class="tag <%= isInactive ? "inactive" : "active" %>"><%= isInactive ? "Inactive" : "Active" %></span></td>
                        <td class="c">
                            <% if (isAdmin) { %>
                                -
                            <% } else { %>
                                <button type="button" class="btn btn-edit act-edit"
                                        data-id="<%= esc(s.getStaffID()) %>"
                                        data-name="<%= esc(s.getStaffName()) %>"
                                        data-sup="<%= esc(s.getSupID()) %>"
                                        data-supname="<%= esc(s.getSupName()) %>"
                                        data-status="<%= esc(s.getStaffStatus()) %>">Edit</button>
                            <% } %>
                        </td>
                    </tr>
                <% } %>
                </tbody>
            </table>

            <% if (rows.isEmpty()) { %>
                <div class="empty"><%= q.isEmpty() ? "No staff accounts found." : "No staff match your search." %></div>
            <% } %>
        </div>

        <% if (total > 0) {
               int from = (pageNo - 1) * size + 1;
               int to = Math.min(pageNo * size, total); %>
            <div class="pager">
                <span>Showing <%= from %>&ndash;<%= to %> of <%= total %></span>
                <span>
                    <% if (pageNo > 1) { %>
                        <a href="StaffMgmtServlet?status=<%= status %>&q=<%= qParam %>&page=<%= pageNo - 1 %>">&larr; Previous</a>
                    <% } else { %>
                        <span class="off">&larr; Previous</span>
                    <% } %>
                    &nbsp;Page <%= pageNo %> of <%= pages %>&nbsp;
                    <% if (pageNo < pages) { %>
                        <a href="StaffMgmtServlet?status=<%= status %>&q=<%= qParam %>&page=<%= pageNo + 1 %>">Next &rarr;</a>
                    <% } else { %>
                        <span class="off">Next &rarr;</span>
                    <% } %>
                </span>
            </div>
        <% } %>
        </div>

        <!-- Add Staff dialog -->
        <div class="modal" id="addModal">
            <div class="mbox">
                <h2>Add Staff</h2>
                <form action="StaffMgmtServlet" method="post" autocomplete="off">
                    <input type="hidden" name="act" value="add">
                    <input type="hidden" name="status" value="<%= status %>">
                    <input type="hidden" name="q" value="<%= esc(q) %>">
                    <input type="hidden" name="page" value="<%= pageNo %>">

                    <div class="fld">
                        <label for="aName">Full name</label>
                        <input type="text" id="aName" name="name" maxlength="100" required>
                    </div>
                    <div class="fld">
                        <label for="aEmail">Email (used to log in)</label>
                        <input type="email" id="aEmail" name="email" maxlength="50" required>
                    </div>
                    <div class="fld">
                        <label for="aPhone">Phone number</label>
                        <input type="text" id="aPhone" name="phone" maxlength="20" required>
                    </div>
                    <div class="fld">
                        <label for="aPass">Password</label>
                        <div class="pwrow">
                            <input type="text" id="aPass" name="password" minlength="6" maxlength="100" required>
                            <button type="button" id="btnGen">Generate</button>
                        </div>
                        <small>Give this password to the staff member. It is not shown again.</small>
                    </div>
                    <div class="fld">
                        <label for="aSup">Supervisor</label>
                        <select id="aSup" name="supID" required>
                            <option value="" disabled selected hidden>Select a supervisor</option>
                            <% for (Staff c : choices) { %>
                                <option value="<%= esc(c.getStaffID()) %>"><%= esc(c.getStaffName()) %> (<%= esc(c.getStaffID()) %>)</option>
                            <% } %>
                        </select>
                        <small>Only admins can supervise staff.</small>
                    </div>

                    <div class="mactions">
                        <button type="button" class="mbtn cancel" data-close="addModal">Cancel</button>
                        <button type="submit" class="mbtn save">Create account</button>
                    </div>
                </form>
            </div>
        </div>

        <!-- Edit Staff dialog -->
        <div class="modal" id="editModal">
            <div class="mbox">
                <h2 id="eTitle">Edit Staff</h2>
                <form id="editForm" action="StaffMgmtServlet" method="post">
                    <input type="hidden" name="act" value="update">
                    <input type="hidden" name="staffID" id="eID">
                    <input type="hidden" name="status" value="<%= status %>">
                    <input type="hidden" name="q" value="<%= esc(q) %>">
                    <input type="hidden" name="page" value="<%= pageNo %>">

                    <div class="fld">
                        <label for="eName">Staff member</label>
                        <input type="text" id="eName" readonly>
                    </div>
                    <div class="fld">
                        <label for="eSup">Supervisor</label>
                        <select id="eSup" name="supID" required>
                            <option value="" disabled selected hidden>Select a supervisor</option>
                            <% for (Staff c : choices) { %>
                                <option value="<%= esc(c.getStaffID()) %>"><%= esc(c.getStaffName()) %> (<%= esc(c.getStaffID()) %>)</option>
                            <% } %>
                        </select>
                        <small>Only admins can supervise staff.</small>
                    </div>
                    <div class="fld">
                        <label for="eStatus">Status</label>
                        <select id="eStatus" name="newStatus">
                            <option value="Active">Active</option>
                            <option value="Inactive">Inactive</option>
                        </select>
                        <small>An inactive staff member cannot log in.</small>
                    </div>

                    <div class="mactions">
                        <button type="button" class="mbtn cancel" data-close="editModal">Cancel</button>
                        <button type="submit" class="mbtn save">Save</button>
                    </div>
                </form>
            </div>
        </div>

        <!-- Deactivate popup: styled by js/logout.js, so it matches the logout popup -->
        <div class="lo-overlay" id="cfModal">
            <div class="lo-box">
                <h3>AH FLORIST</h3>
                <p id="cfText"></p>
                <div class="lo-btns">
                    <button type="button" class="lo-no" id="cfCancel">Cancel</button>
                    <button type="button" class="lo-yes" id="cfOk">Deactivate</button>
                </div>
            </div>
        </div>

<%@ include file="/WEB-INF/jspf/staff_footer.jspf" %>

<script>
(function () {
    var $ = function (id) { return document.getElementById(id); };

    function show(id) { $(id).classList.add('show'); }
    function hide(id) { $(id).classList.remove('show'); }

    document.querySelectorAll('[data-close]').forEach(function (b) {
        b.addEventListener('click', function () { hide(b.dataset.close); });
    });
    ['addModal', 'editModal'].forEach(function (id) {
        $(id).addEventListener('click', function (e) { if (e.target === $(id)) hide(id); });
    });
    document.addEventListener('keydown', function (e) {
        if (e.key !== 'Escape') return;
        if ($('cfModal').classList.contains('show')) { hide('cfModal'); return; }   // close the popup only
        hide('addModal'); hide('editModal');
    });

    // ---- Add ----
    $('btnAdd').addEventListener('click', function () {
        $('aName').value = ''; $('aEmail').value = ''; $('aPhone').value = ''; $('aPass').value = '';
        $('aSup').selectedIndex = 0;          // back to "Select a supervisor"
        show('addModal');
        $('aName').focus();
    });

    // Random password (letters and digits, no look-alike characters)
    $('btnGen').addEventListener('click', function () {
        var chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789';
        var arr = new Uint32Array(10);
        crypto.getRandomValues(arr);
        var pw = '';
        for (var i = 0; i < arr.length; i++) pw += chars.charAt(arr[i] % chars.length);
        $('aPass').value = pw;
    });

    // ---- Edit ----
    var oldStatus = '';                       // status when the edit dialog was opened
    // Listen on the results area, so Edit still works after a live search replaces the rows
    $('results').addEventListener('click', function (e) {
        var b = e.target.closest('.act-edit');
        if (!b) return;

        var d = b.dataset;
        var sel = $('eSup');

        // Remove an option added for a previous staff member's current supervisor
        Array.prototype.slice.call(sel.options).forEach(function (o) {
            if (o.dataset.temp) sel.removeChild(o);
        });

        $('eTitle').textContent = 'Edit Staff ' + d.id;
        $('eID').value = d.id;
        $('eName').value = d.name;
        $('eStatus').value = d.status;
        oldStatus = d.status;

        // The current supervisor may not be in the list (for example an inactive admin): add it so nothing changes by accident
        if (d.sup && !Array.prototype.some.call(sel.options, function (o) { return o.value === d.sup; })) {
            var opt = document.createElement('option');
            opt.value = d.sup;
            opt.textContent = (d.supname || d.sup) + ' (' + d.sup + ', current)';
            opt.dataset.temp = '1';
            sel.appendChild(opt);
        }

        if (d.sup) {
            sel.value = d.sup;
        } else {
            sel.selectedIndex = 0;        // no supervisor yet: the admin must choose one
        }

        show('editModal');
    });

    // ---- Live search ----
    var box = document.querySelector('input[name="q"]:not([type="hidden"])');   // search box in the topbar
    var timer = null;
    var latest = 0;

    function liveSearch() {
        var text = box.value.trim();
        var mine = ++latest;
        var url = 'StaffMgmtServlet?status=<%= status %>&q=' + encodeURIComponent(text);

        fetch(url)
            .then(function (r) { return r.text(); })
            .then(function (html) {
                if (mine !== latest) return;          // an older reply, ignore it
                var doc = new DOMParser().parseFromString(html, 'text/html');
                var fresh = doc.getElementById('results');
                if (!fresh) { window.location.href = url; return; }   // for example the session expired

                $('results').innerHTML = fresh.innerHTML;

                // Keep the tabs and the dialogs in step with the new search
                var newTabs = doc.querySelectorAll('.tabs a.tab');
                document.querySelectorAll('.tabs a.tab').forEach(function (a, i) {
                    if (newTabs[i]) a.setAttribute('href', newTabs[i].getAttribute('href'));
                });
                document.querySelectorAll('input[type="hidden"][name="q"]').forEach(function (h) { h.value = text; });
                document.querySelectorAll('input[type="hidden"][name="page"]').forEach(function (h) { h.value = 1; });
                history.replaceState(null, '', url);
            })
            .catch(function (err) { console.error(err); });
    }

    if (box) {
        box.addEventListener('input', function () {
            clearTimeout(timer);
            timer = setTimeout(liveSearch, 250);      // wait for a short pause in typing
        });
        if (box.form) {
            box.form.addEventListener('submit', function (e) {
                e.preventDefault();
                clearTimeout(timer);
                liveSearch();
            });
        }
    }

    // ---- Confirm before deactivating ----
    $('editForm').addEventListener('submit', function (e) {
        if ($('eStatus').value !== 'Inactive' || oldStatus === 'Inactive') return;
        e.preventDefault();
        $('cfText').textContent = 'Are you sure you want to deactivate "' + $('eName').value + '" ('
            + $('eID').value + ')? They will not be able to log in.';
        show('cfModal');
        $('cfCancel').focus();
    });
    $('cfCancel').addEventListener('click', function () { hide('cfModal'); });
    $('cfOk').addEventListener('click', function () { $('editForm').submit(); });
    $('cfModal').addEventListener('click', function (e) { if (e.target === $('cfModal')) hide('cfModal'); });
})();
</script>
    <script src="js/logout.js"></script>
</body>
</html>