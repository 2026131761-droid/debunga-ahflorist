<%@ page contentType="text/html; charset=UTF-8" import="model.Customer" %>
<%!
    private String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&").replace("<", "<")
                .replace(">", ">").replace("\"", "");
    }
    private String pick(Object formValue, String dbValue) {
        return (formValue != null) ? (String) formValue : (dbValue == null ? "" : dbValue);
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

    Customer c = (Customer) request.getAttribute("customer");
    if (c == null) {
        response.sendRedirect("ProfileServlet");
        return;
    }

    String name     = pick(request.getAttribute("fName"),     c.getCustName());
    String username = pick(request.getAttribute("fUsername"), c.getCustUsername());
    String phone    = pick(request.getAttribute("fPhone"),    c.getCustNumHP());
    String email    = pick(request.getAttribute("fEmail"),    c.getCustEmail());
    String address  = pick(request.getAttribute("fAddress"),  c.getCustAddress());

    String error = (String) request.getAttribute("error");
    boolean saved = request.getParameter("saved") != null;

    String pwOk  = (String) session.getAttribute("pwOk");
    String pwErr = (String) session.getAttribute("pwErr");
    session.removeAttribute("pwOk");
    session.removeAttribute("pwErr");

    boolean startEdit = (error != null);
    String ro = startEdit ? "" : "readonly";

    String initial = (c.getCustName() == null || c.getCustName().trim().isEmpty())
            ? "?" : c.getCustName().trim().substring(0, 1).toUpperCase();

    String activePage = "profile";
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>My Profile - AH Florist</title>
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
        .content p.sub { font-size: 12px; color: #666; margin: 0 0 26px; }

        .msg { padding: 10px 14px; border-radius: 10px; font-size: 13px; margin-bottom: 16px; }
        .msg.ok  { background: #e5f0dc; color: #3b5a2a; }
        .msg.err { background: #f7dcdc; color: #8a2222; }

        .row { display: flex; align-items: flex-start; gap: 14px; margin-bottom: 16px; }
        .row label { width: 84px; font-size: 11px; color: #6b6b3a; padding-top: 11px; letter-spacing: .3px; flex-shrink: 0; }
        .row input, .row textarea { flex: 1; border: 1px solid #cfcfcf; border-radius: 8px; padding: 10px 12px;
                                    font-size: 13px; font-family: inherit; color: #333; min-width: 0; }
        .row input:focus, .row textarea:focus { outline: 2px solid #8b8756; }
        .row textarea { min-height: 72px; resize: vertical; }
        .row input[readonly], .row textarea[readonly] { background: #fafafa; border-color: #e6e6e6; cursor: default; outline: none; }
        .row textarea[readonly] { resize: none; }

        .inline { display: flex; gap: 14px; flex: 1; align-items: flex-start; min-width: 0; }
        .inline label.mid { width: auto; padding-top: 11px; }
        .actions { text-align: right; margin-top: 22px; }
        body.cust .save { background: linear-gradient(90deg, #8b8756, #3f4228); color: #fff; border: none;
                          border-radius: 30px; padding: 11px 30px; font-size: 12px; cursor: pointer; }
        body.cust .save:hover { filter: brightness(.95); }

        /* Kad Change Password */
        .pw-card { margin-top: 34px; border: 1px solid #c9c7a8; border-radius: 18px; background: #fafaf6; padding: 26px 34px 30px; }
        .pw-card h2 { font-size: 16px; font-weight: 500; color: #5a5a2a; margin: 0 0 18px; }
        .pw-field { margin-bottom: 14px; }
        .pw-field label { display: block; font-size: 11px; color: #6b6b3a; letter-spacing: .3px; margin-bottom: 5px; }
        .pw-field input { width: 100%; border: 1px solid #cfcfcf; border-radius: 8px; padding: 10px 12px;
                          font-size: 13px; font-family: inherit; color: #333; background: #fff; }
        .pw-field input:focus { outline: 2px solid #8b8756; }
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
        .pw-hint { font-size: 11px; color: #8a2222; min-height: 14px; margin: -4px 0 6px; }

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
            .content { padding: 22px 16px 30px; }
            .row { flex-direction: column; gap: 4px; } .row label { padding-top: 0; width: auto; }
            .inline { flex-direction: column; width: 100%; } .inline label.mid { padding-top: 6px; }
            .row input, .row textarea { width: 100%; flex: none; }
            .pw-card { padding: 20px 16px 24px; } .pw-pair { flex-direction: column; gap: 0; }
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
                <a href="ProfileServlet" class="active">My Profile</a>
                <a href="PurchaseServlet">My Purchase</a>
            </nav>
        </aside>

        <div class="content">
            <h1>My Profile</h1>
            <p class="sub">Manage and protect your account</p>

            <% if (saved) { %><div class="msg ok">Profile updated successfully.</div><% } %>
            <% if (error != null) { %><div class="msg err"><%= esc(error) %></div><% } %>

            <form id="profileForm" action="ProfileServlet" method="post">
                <div class="row">
                    <label>NAME</label>
                    <input type="text" name="name" maxlength="100" value="<%= esc(name) %>" required <%= ro %>>
                </div>
                <div class="row">
                    <label>USERNAME</label>
                    <input type="text" id="username" name="username" maxlength="50" value="<%= esc(username) %>" required <%= ro %>>
                </div>
                <div class="row">
                    <label>PHONE. NO</label>
                    <div class="inline">
                        <input type="text" name="phone" maxlength="20" value="<%= esc(phone) %>" required <%= ro %>>
                        <label class="mid" style="font-size:11px;color:#6b6b3a">E-MAIL</label>
                        <input type="email" name="email" maxlength="50" value="<%= esc(email) %>" required <%= ro %>>
                    </div>
                </div>
                <div class="row">
                    <label>ADDRESS</label>
                    <textarea name="address" maxlength="255" placeholder="Delivery address" <%= ro %>><%= esc(address) %></textarea>
                </div>
                <div class="actions">
                    <button type="button" id="editBtn" class="save"><%= startEdit ? "Save" : "Edit" %></button>
                </div>
            </form>

            <div class="pw-card">
                <h2>Change Password</h2>

                <% if (pwOk != null)  { %><div class="msg ok"><%= esc(pwOk) %></div><% } %>
                <% if (pwErr != null) { %><div class="msg err"><%= esc(pwErr) %></div><% } %>

                <form id="pwForm" action="ChangePasswordServlet" method="post" autocomplete="off">
                    <div class="pw-field">
                        <label for="currentPw">CURRENT PASSWORD</label>
                        <div class="pw-wrap">
                            <input type="password" id="currentPw" name="currentPassword" required>
                            <button type="button" class="pw-eye" data-target="currentPw" aria-label="Show password" tabindex="-1">
                                <svg viewBox="0 0 24 24"><path d="M1 12s4-7 11-7 11 7 11 7-4 7-11 7S1 12 1 12z"/><circle cx="12" cy="12" r="3"/><path class="slash" d="M3 3l18 18"/></svg>
                            </button>
                        </div>
                    </div>

                    <div class="pw-pair">
                        <div class="pw-field">
                            <label for="newPw">NEW PASSWORD</label>
                            <div class="pw-wrap">
                                <input type="password" id="newPw" name="newPassword" minlength="6" maxlength="50" data-strength required>
                                <button type="button" class="pw-eye" data-target="newPw" aria-label="Show password" tabindex="-1">
                                    <svg viewBox="0 0 24 24"><path d="M1 12s4-7 11-7 11 7 11 7-4 7-11 7S1 12 1 12z"/><circle cx="12" cy="12" r="3"/><path class="slash" d="M3 3l18 18"/></svg>
                                </button>
                            </div>
                        </div>
                        <div class="pw-field">
                            <label for="confirmPw">CONFIRM NEW PASSWORD</label>
                            <div class="pw-wrap">
                                <input type="password" id="confirmPw" name="confirmPassword" minlength="6" maxlength="50" required>
                                <button type="button" class="pw-eye" data-target="confirmPw" aria-label="Show password" tabindex="-1">
                                    <svg viewBox="0 0 24 24"><path d="M1 12s4-7 11-7 11 7 11 7-4 7-11 7S1 12 1 12z"/><circle cx="12" cy="12" r="3"/><path class="slash" d="M3 3l18 18"/></svg>
                                </button>
                            </div>
                        </div>
                    </div>

                    <div class="pw-hint" id="pwHint"></div>

                    <div class="actions" style="margin-top:6px">
                        <button type="submit" class="save">Change Password</button>
                    </div>
                </form>
            </div>
        </div>
      </div>
    </div>

    <script>
        (function () {
            var form = document.getElementById('profileForm');
            var btn  = document.getElementById('editBtn');
            var fields = form.querySelectorAll('input[type=text]:not([data-locked]), input[type=email], textarea');
            var editing = <%= startEdit %>;

            btn.addEventListener('click', function () {
                if (!editing) {
                    editing = true;
                    for (var i = 0; i < fields.length; i++) fields[i].readOnly = false;
                    btn.textContent = 'Save';
                    fields[0].focus();
                } else if (form.reportValidity()) {
                    form.submit();
                }
            });

            form.addEventListener('submit', function (e) {
                if (!editing) e.preventDefault();
            });
        })();
    </script>
    <script>
        (function () {
            var form = document.getElementById('pwForm');
            var cur  = document.getElementById('currentPw');
            var np   = document.getElementById('newPw');
            var cp   = document.getElementById('confirmPw');
            var hint = document.getElementById('pwHint');

            function check() {
                if (cp.value.length > 0 && np.value !== cp.value) {
                    hint.textContent = 'New password and confirm password do not match.';
                    return false;
                }
                if (np.value.length > 0 && np.value === cur.value) {
                    hint.textContent = 'New password must be different from current password.';
                    return false;
                }
                hint.textContent = '';
                return true;
            }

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

            np.addEventListener('input', check);
            cp.addEventListener('input', check);
            cur.addEventListener('input', check);

            form.addEventListener('submit', function (e) {
                if (!check()) e.preventDefault();
            });
        })();
    </script>
    <script src="js/pw-strength.js"></script>
    <script src="js/logout.js"></script>
</body>
</html>