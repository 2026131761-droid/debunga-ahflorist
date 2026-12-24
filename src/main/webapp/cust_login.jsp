<%@ page contentType="text/html; charset=UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core"%>
<c:set var="ctx" value="${pageContext.request.contextPath}" />
<%!
    private String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;")
                .replace(">", "&gt;").replace("\"", "&quot;");
    }
%>
<%
    String error      = (String) request.getAttribute("error");
    String email      = esc((String) request.getAttribute("email"));
    String registered = request.getParameter("registered");
    String loggedOut  = request.getParameter("loggedout");
%>
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Log In - AH Florist</title>
  <link rel="icon" href="${ctx}/images/logo.png">
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Bodoni+Moda:wght@400;500&family=Inter:wght@300;400;500&family=Jost:wght@300;400;500&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="${ctx}/css/style.css?v=3">
</head>
<body>

  <!-- ================= NAVBAR (same as homepage) ================= -->
  <header class="navbar" id="navbar">
    <a href="${ctx}/homepage.jsp" class="logo">
      <img src="${ctx}/images/logo.png" alt="" class="logo-img">
      <span>AH FLORIST</span>
    </a>
    <nav class="nav-links">
      <a href="${ctx}/homepage.jsp#home">HOME</a>
      <a href="${ctx}/homepage.jsp#testimony">TESTIMONY</a>
      <a href="${ctx}/homepage.jsp#about">ABOUT US</a>
      <a href="${ctx}/homepage.jsp#faq">FAQ</a>
      <div class="login-menu">
        <button type="button" class="btn btn-dark login-btn" id="loginBtn"
                aria-haspopup="true" aria-expanded="false" aria-controls="loginDropdown">
          LOG IN <span class="caret"></span>
        </button>
        <ul class="login-dropdown" id="loginDropdown">
          <li><a href="${ctx}/cust_login.jsp?role=customer"><strong>Customer</strong><small>Order flowers &amp; track your orders</small></a></li>
          <li><a href="${ctx}/staff_login.jsp?role=staff"><strong>Staff</strong><small>Manage orders &amp; stock</small></a></li>
        </ul>
      </div>
    </nav>
  </header>

  <main class="auth">

    <div class="auth-card">
      <h1>Customer Log In</h1>
      <p class="auth-sub">Welcome back. Log in to order your flowers.</p>

      <% if (error != null) { %>
        <div class="auth-msg error" role="alert"><%= esc(error) %></div>
      <% } else if (registered != null) { %>
        <div class="auth-msg ok" role="status">Account created. Please log in.</div>
      <% } else if (loggedOut != null) { %>
        <div class="auth-msg ok" role="status">You have logged out.</div>
      <% } %>

      <form class="auth-form" action="CustLoginServlet" method="post">
        <input type="text" name="email" placeholder="Email or username" value="<%= email %>" autocomplete="username" required>
        
        <div class="pw-wrap">
          <input type="password" name="password" id="password" placeholder="Password" autocomplete="current-password" required>
          <button type="button" class="pw-toggle" id="pwToggle" aria-label="Show password" title="Show / hide password">
            <svg viewBox="0 0 24 24" aria-hidden="true">
              <path d="M1 12s4-7 11-7 11 7 11 7-4 7-11 7S1 12 1 12z"/>
              <circle cx="12" cy="12" r="3"/>
              <line class="slash" x1="3" y1="3" x2="21" y2="21"/>
            </svg>
          </button>
        </div>

        <button type="submit" class="btn btn-light">LOG IN</button>
      </form>

      <p class="auth-switch">Don't have an account? <a href="${ctx}/cust_signup.jsp">Sign up here</a></p>
    </div>
  </main>

  <!-- ================= FOOTER ================= -->
  <footer class="footer footer-wide">
    <div class="footer-inner">

      <div class="footer-col">
        <h3>Shop</h3>
        <nav class="footer-nav">
          <a href="${ctx}/homepage.jsp#home">Home</a>
          <a href="${ctx}/homepage.jsp#work">Services</a>
          <a href="${ctx}/homepage.jsp#about">About</a>
        </nav>
      </div>

      <div class="footer-col">
        <h3>Our Store</h3>
        <p>7, Jalan Lagenda 9<br>Taman Satu Lagenda<br>75400 Melaka</p>
        <p>Monday&ndash;Sunday : 10am&ndash;10pm</p>
      </div>

      <div class="footer-col">
        <h3>Customer Service</h3>
        <p>Tel: <a href="tel:+60126469735">0126469735</a><br>
 			  Email: <a href="mailto:amirahhamer20@yahoo.com">amirahhamer20@yahoo.com</a></p>
   
        <div class="social">
          <a href="https://www.instagram.com/amirahamerflorist/" aria-label="Instagram" target="_blank" rel="noopener noreferrer"></a>
          <a href="https://www.facebook.com/AmirahamerFlorist" aria-label="Facebook" target="_blank" rel="noopener noreferrer"></a>
          <a href="https://wa.me/60126469735?text=HII%20AmirahHameer%20Florist%2C%20I%20would%20like%20to%20know%20about%20the%20bouquet." aria-label="WhatsApp" target="_blank" rel="noopener noreferrer"></a>
        </div>

        <p class="copy">&copy; 2026 AH Florist</p>
      </div>

    </div>
  </footer>

  <!-- main.js handles navbar scroll + LOG IN dropdown (the other sections are skipped safely if missing) -->
  <script src="${ctx}/js/main.js"></script>
  <script>
    // Show / hide password
    var pw = document.getElementById('password');
    var pwToggle = document.getElementById('pwToggle');
    pwToggle.addEventListener('click', function () {
      var show = pw.type === 'password';
      pw.type = show ? 'text' : 'password';
      pwToggle.classList.toggle('showing', show);
      pwToggle.setAttribute('aria-label', show ? 'Hide password' : 'Show password');
    });
  </script>
</body>
</html>
