<%@ page contentType="text/html; charset=UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core"%>
<c:set var="ctx" value="${pageContext.request.contextPath}" />
<%!
    // escape so values typed by the user are safe to show again inside the form
    private String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;")
                .replace(">", "&gt;").replace("\"", "&quot;");
    }
%>
<%
    String error = (String) request.getAttribute("error");
    String name  = esc((String) request.getAttribute("name"));
    String phone = esc((String) request.getAttribute("phone"));
    String email = esc((String) request.getAttribute("email"));
%>
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Sign Up - AH Florist</title>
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
      <h1>Sign Up</h1>
      <p class="auth-sub">Create an account to start ordering.</p>

      <% if (error != null) { %>
        <div class="auth-msg error" role="alert"><%= esc(error) %></div>
      <% } %>

      <form class="auth-form" action="CustSignUpServlet" method="post">
        <input type="text"     name="name"     placeholder="Name"         maxlength="100" value="<%= name %>"  autocomplete="name" required>
        <input type="text"     name="phone"    placeholder="Phone No."    maxlength="15"  value="<%= phone %>" autocomplete="tel" required>
        <input type="email"    name="email"    placeholder="E-mail"       maxlength="50"  value="<%= email %>" autocomplete="email" required>
        <input type="password" name="password" placeholder="New Password" minlength="6" maxlength="100" autocomplete="new-password" data-strength="dark" required>

        <button type="submit" class="btn btn-light">SIGN UP</button>
      </form>

      <p class="auth-switch">Already have an account? <a href="${ctx}/cust_login.jsp?role=customer">Log in</a></p>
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

  <!-- main.js handles the navbar scroll and the LOG IN dropdown -->
  <script src="${ctx}/js/main.js"></script>
  <!-- pw-strength.js shows the password strength meter on inputs that have data-strength -->
  <script src="${ctx}/js/pw-strength.js"></script>
</body>
</html>