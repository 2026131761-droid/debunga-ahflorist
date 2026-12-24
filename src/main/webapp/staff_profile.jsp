<%@ page contentType="text/html; charset=UTF-8" import="model.Staff" %>
<%!
    // esc() is already declared in staff_header.jspf, so it is NOT declared again here
    private String pick(Object formValue, String dbValue) {
        return (formValue != null) ? (String) formValue : (dbValue == null ? "" : dbValue);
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

    Staff s = (Staff) request.getAttribute("staff");
    if (s == null) {                      // opened directly, not through StaffProfileServlet
        response.sendRedirect("StaffProfileServlet");
        return;
    }

    // The supervisor of this staff member (null for admins, or if none is assigned)
    Staff sup = (Staff) request.getAttribute("supervisor");
    boolean viewerIsAdmin = "admin".equals(session.getAttribute("subRole"));
    String supInitial = (sup == null || sup.getStaffName() == null || sup.getStaffName().trim().isEmpty())
            ? "?" : sup.getStaffName().trim().substring(0, 1).toUpperCase();

    String username = pick(request.getAttribute("fUsername"), s.getStaffUsername());
    String name     = pick(request.getAttribute("fName"),     s.getStaffName());
    String email    = pick(request.getAttribute("fEmail"),    s.getStaffEmail());
    String phone    = pick(request.getAttribute("fPhone"),    s.getStaffNumHP());
    String address  = pick(request.getAttribute("fAddress"),  s.getStaffAddress());

    String error = (String) request.getAttribute("error");

    // Success message from StaffProfileServlet (read once, then removed)
    String flashOk = (String) session.getAttribute("flashOk");
    session.removeAttribute("flashOk");

    // If saving failed, reopen in edit mode
    boolean startEdit = (error != null);
    String ro = startEdit ? "" : "readonly";

    String activePage = "profile";        // REQUIRED before the header include
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>My Profile - AH Florist</title>
    <link rel="stylesheet" href="css/staff.css">
    <style>
        .pf-sub { font-size: var(--fs-body); color: #666; margin: -10px 0 22px; }
        .pf-card { width: 100%; box-sizing: border-box; background: #fff; border: 1px solid #d6c98a; border-radius: 14px;
                   padding: 26px 32px 28px; margin-bottom: 24px; }
        .pf-card h2 { font-size: var(--fs-heading); font-weight: 500; color: #5a5a2a; margin: 0 0 6px; }
        .pf-card .hint { font-size: var(--fs-small); color: #777; margin: 0 0 16px; }

        /* My Supervisor card */
        .sup { display: flex; align-items: center; gap: 18px; margin-top: 14px; }
        .sup .av { flex: none; width: 54px; height: 54px; border-radius: 50%;
                   background: linear-gradient(135deg, #8a8450, #4a4f2a); color: #fff;
                   display: flex; align-items: center; justify-content: center; font-family: Georgia, serif; font-size: var(--fs-brand); }
        .sup dl { margin: 0; display: grid; grid-template-columns: 70px 1fr; row-gap: 7px; column-gap: 12px; font-size: var(--fs-body); min-width: 0; }
        .sup dt { font-size: var(--fs-label); color: #6b6b3a; text-transform: uppercase; letter-spacing: .3px; padding-top: 1px; }
        .sup dd { margin: 0; color: #3d3d2f; word-break: break-word; }
        .sup dd a { color: #3d3d2f; text-decoration: none; border-bottom: 1px solid #c9cfb4; }
        .sup dd a:hover { border-bottom-color: #3d3d2f; }
        .sup-none { font-size: var(--fs-body); color: #777; margin: 12px 0 0; }

        .row { display: flex; align-items: flex-start; gap: 14px; margin-bottom: 16px; }
        .row label { width: 80px; font-size: var(--fs-label); color: #6b6b3a; padding-top: 10px; letter-spacing: .3px; text-transform: uppercase; flex-shrink: 0; }
        .row input, .row textarea { flex: 1; border: 1px solid #cfcfcf; border-radius: 8px; padding: 9px 12px;
                                    font-size: var(--fs-body); font-family: inherit; color: #333; min-width: 0; background: #fff; }
        .row input:focus, .row textarea:focus { outline: 2px solid #b8a14f; }
        .row textarea { min-height: 62px; resize: vertical; }
        .row input[readonly], .row textarea[readonly] { background: #fafafa; border-color: #e6e6e6; cursor: default; outline: none; }
        .row textarea[readonly] { resize: none; }
        .inline { display: flex; gap: 14px; flex: 1; align-items: flex-start; min-width: 0; }
        .inline label.mid { width: auto; }

        .actions { text-align: right; margin-top: 20px; }
        .btn-main { background: #26352a; color: #fff; border: none; border-radius: 6px; padding: 10px 28px; font-size: var(--fs-body); cursor: pointer; }
        .btn-main:hover { background: #3a4a3e; }
        .btn-ghost { background: transparent; color: #4a4f2a; border: 1px solid #c9cfb4; border-radius: 6px; padding: 10px 22px; font-size: var(--fs-body); cursor: pointer; margin-right: 8px; }
        .btn-ghost:hover { background: #e6e9e0; }

        /* Change Password card */
        .pw-field { margin-bottom: 14px; }
        .pw-field label { display: block; font-size: var(--fs-label); color: #6b6b3a; letter-spacing: .3px; margin-bottom: 5px; text-transform: uppercase; }
        .pw-field input { width: 100%; box-sizing: border-box; border: 1px solid #cfcfcf; border-radius: 8px; padding: 9px 12px;
                          font-size: var(--fs-body); font-family: inherit; color: #333; background: #fff; }
        .pw-field input:focus { outline: 2px solid #b8a14f; }
        .pw-wrap { position: relative; }
        .pw-wrap input { padding-right: 40px; }
        .pw-wrap input::-ms-reveal, .pw-wrap input::-ms-clear { display: none; }
        .pw-eye { position: absolute; right: 8px; top: 50%; transform: translateY(-50%); width: 28px; height: 28px;
                  background: none; border: none; padding: 0; cursor: pointer; display: flex; align-items: center; justify-content: center; }
        .pw-eye svg { width: 18px; height: 18px; stroke: #6b6b3a; fill: none; stroke-width: 1.7; stroke-linecap: round; stroke-linejoin: round; }
        .pw-eye:hover svg { stroke: #3d3d2f; }
        .pw-eye .slash { display: none; }
        .pw-eye.on .slash { display: block; }
        .pw-pair { display: flex; gap: 30px; }
        .pw-pair .pw-field { flex: 1; min-width: 0; }
        .pw-hint { font-size: var(--fs-small); color: #8a2222; min-height: 14px; margin: -4px 0 6px; }

        @media (max-width: 700px) {
            .pf-card { padding: 20px 18px 24px; }
            .row { flex-direction: column; gap: 4px; } .row label { padding-top: 0; width: auto; }
            .row input, .row textarea, .inline { width: 100%; box-sizing: border-box; }
            .inline { flex-direction: column; }
            .pw-pair { flex-direction: column; gap: 0; }
            .sup { align-items: flex-start; }
        }
    </style>
</head>
<body class="staff">

<%@ include file="/WEB-INF/jspf/staff_header.jspf" %>

    <h1 class="pagetitle">My Profile</h1>
    <p class="pf-sub">Manage and protect your account</p>

    <% if (flashOk != null) { %><div class="msg ok"><%= esc(flashOk) %></div><% } %>
    <% if (error != null)   { %><div class="msg err"><%= esc(error) %></div><% } %>

    <!-- ========== MY SUPERVISOR ========== -->
    <div class="pf-card">
        <h2>My Supervisor</h2>
        <% if (sup != null) { %>
            <div class="sup">
                <div class="av" aria-hidden="true"><%= esc(supInitial) %></div>
                <dl>
                    <dt>Name</dt>
                    <dd><%= esc(sup.getStaffName()) %></dd>
                    <dt>Email</dt>
                    <dd>
                        <% if (sup.getStaffEmail() != null && !sup.getStaffEmail().trim().isEmpty()) { %>
                            <a href="mailto:<%= esc(sup.getStaffEmail()) %>"><%= esc(sup.getStaffEmail()) %></a>
                        <% } else { %>-<% } %>
                    </dd>
                    <dt>Phone</dt>
                    <dd>
                        <% if (sup.getStaffNumHP() != null && !sup.getStaffNumHP().trim().isEmpty()) { %>
                            <a href="tel:<%= esc(sup.getStaffNumHP()) %>"><%= esc(sup.getStaffNumHP()) %></a>
                        <% } else { %>-<% } %>
                    </dd>
                </dl>
            </div>
        <% } else if (viewerIsAdmin) { %>
            <p class="sup-none">You are an admin, so you do not have a supervisor.</p>
        <% } else { %>
            <p class="sup-none">No supervisor has been assigned to you yet. Please contact an admin.</p>
        <% } %>
    </div>

    <!-- ========== PROFILE ========== -->
    <div class="pf-card">
        <form id="profileForm" action="StaffProfileServlet" method="post" autocomplete="off">
            <div class="row">
                <label>Name</label>
                <input type="text" name="name" maxlength="100" value="<%= esc(name) %>" required <%= ro %>>
            </div>

            <div class="row">
                <label>Username</label>
                <input type="text" name="username" maxlength="50" value="<%= esc(username) %>" required <%= ro %>>
            </div>

            <div class="row">
                <label>Phone. No</label>
                <div class="inline">
                    <input type="text" name="phone" maxlength="20" value="<%= esc(phone) %>" required <%= ro %>>
                    <label class="mid" style="font-size:10px;color:#6b6b3a">E-MAIL</label>
                    <input type="email" name="email" maxlength="100" value="<%= esc(email) %>" required <%= ro %>>
                </div>
            </div>

            <div class="row">
                <label>Address</label>
                <textarea name="address" maxlength="255" placeholder="Address" <%= ro %>><%= esc(address) %></textarea>
            </div>

            <div class="actions">
                <button type="button" id="cancelBtn" class="btn-ghost" <%= startEdit ? "" : "hidden" %>>Cancel</button>
                <button type="button" id="editBtn" class="btn-main"><%= startEdit ? "Save" : "Edit" %></button>
            </div>
        </form>
    </div>

    <!-- ========== CHANGE PASSWORD ==========
         These fields have form="profileForm" so they are sent together with the form above
         (StaffProfileServlet accepts both in one POST). -->
    <div class="pf-card">
        <h2>Change Password</h2>
        <p class="hint">Optional. Fill this in only if you want to change your password.</p>

        <div class="pw-field">
            <label for="currentPw">Current password</label>
            <div class="pw-wrap">
                <input type="password" id="currentPw" name="currentPassword" form="profileForm" autocomplete="off">
                <button type="button" class="pw-eye" data-target="currentPw" aria-label="Show password" tabindex="-1">
                    <svg viewBox="0 0 24 24"><path d="M1 12s4-7 11-7 11 7 11 7-4 7-11 7S1 12 1 12z"/><circle cx="12" cy="12" r="3"/><path class="slash" d="M3 3l18 18"/></svg>
                </button>
            </div>
        </div>

        <div class="pw-pair">
            <div class="pw-field">
                <label for="newPw">New password</label>
                <div class="pw-wrap">
                    <input type="password" id="newPw" name="newPassword" form="profileForm" minlength="6" maxlength="100" autocomplete="new-password" data-strength>
                    <button type="button" class="pw-eye" data-target="newPw" aria-label="Show password" tabindex="-1">
                        <svg viewBox="0 0 24 24"><path d="M1 12s4-7 11-7 11 7 11 7-4 7-11 7S1 12 1 12z"/><circle cx="12" cy="12" r="3"/><path class="slash" d="M3 3l18 18"/></svg>
                    </button>
                </div>
            </div>
            <div class="pw-field">
                <label for="confirmPw">Confirm new password</label>
                <div class="pw-wrap">
                    <input type="password" id="confirmPw" name="confirmPassword" form="profileForm" minlength="6" maxlength="100" autocomplete="new-password">
                    <button type="button" class="pw-eye" data-target="confirmPw" aria-label="Show password" tabindex="-1">
                        <svg viewBox="0 0 24 24"><path d="M1 12s4-7 11-7 11 7 11 7-4 7-11 7S1 12 1 12z"/><circle cx="12" cy="12" r="3"/><path class="slash" d="M3 3l18 18"/></svg>
                    </button>
                </div>
            </div>
        </div>

        <div class="pw-hint" id="pwHint"></div>

        <div class="actions" style="margin-top:6px">
            <button type="button" id="pwBtn" class="btn-main">Change Password</button>
        </div>
    </div>

    <script>
        (function () {
            var form = document.getElementById('profileForm');
            var editBtn = document.getElementById('editBtn');
            var cancelBtn = document.getElementById('cancelBtn');
            var fields = form.querySelectorAll('input[type=text], input[type=email], textarea');
            var cur = document.getElementById('currentPw');
            var np  = document.getElementById('newPw');
            var cp  = document.getElementById('confirmPw');
            var hint = document.getElementById('pwHint');
            var editing = <%= startEdit %>;

            function setEditing(on) {
                editing = on;
                for (var i = 0; i < fields.length; i++) fields[i].readOnly = !on;
                cancelBtn.hidden = !on;
                editBtn.textContent = on ? 'Save' : 'Edit';
            }

            // Password check in the browser (the server checks again)
            function pwOk(needNew) {
                var typing = np.value.length > 0 || cp.value.length > 0;
                if (!typing) {
                    hint.textContent = needNew ? 'Enter your new password.' : '';
                    return !needNew;
                }
                if (cur.value.length === 0) { hint.textContent = 'Enter your current password to change it.'; return false; }
                if (np.value !== cp.value)  { hint.textContent = 'New password and confirmation do not match.'; return false; }
                if (np.value === cur.value) { hint.textContent = 'New password must be different from your current password.'; return false; }
                hint.textContent = '';
                return true;
            }
            cur.addEventListener('input', function () { pwOk(false); });
            np.addEventListener('input',  function () { pwOk(false); });
            cp.addEventListener('input',  function () { pwOk(false); });

            // Edit -> Save
            editBtn.addEventListener('click', function () {
                if (!editing) {
                    setEditing(true);
                    fields[0].focus();
                } else if (form.reportValidity() && pwOk(false)) {
                    form.submit();
                }
            });

            // Cancel: reload so every field goes back to the saved values
            cancelBtn.addEventListener('click', function () {
                window.location.href = 'StaffProfileServlet';
            });

            // Change Password: submit the same form (profile fields are sent with their current values)
            document.getElementById('pwBtn').addEventListener('click', function () {
                if (form.reportValidity() && pwOk(true)) form.submit();
            });

            // Pressing Enter does not submit the form directly
            form.addEventListener('submit', function (e) { e.preventDefault(); });

            // Show / hide password
            var eyes = document.querySelectorAll('.pw-eye');
            for (var i = 0; i < eyes.length; i++) {
                eyes[i].addEventListener('click', function () {
                    var input = document.getElementById(this.getAttribute('data-target'));
                    var show = input.type === 'password';
                    input.type = show ? 'text' : 'password';
                    this.classList.toggle('on', show);
                    this.setAttribute('aria-label', show ? 'Hide password' : 'Show password');
                });
            }
        })();
    </script>
    <script src="js/pw-strength.js"></script>
    <script src="js/logout.js?v=2"></script>

<%@ include file="/WEB-INF/jspf/staff_footer.jspf" %>