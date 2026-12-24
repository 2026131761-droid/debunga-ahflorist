<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib prefix="c" uri="jakarta.tags.core"%>
<%@ taglib prefix="fn" uri="jakarta.tags.functions"%>
<%-- Opened directly? Go through HomeServlet first so the featured products and reviews are loaded --%>
<c:if test="${empty homeLoaded}"><c:redirect url="/HomeServlet" /></c:if>
<c:set var="ctx" value="${pageContext.request.contextPath}" />
<c:set var="isCustomer" value="${sessionScope.userRole eq 'customer'}" />
<c:set var="anyUser" value="${not empty sessionScope.userRole}" />
<%-- URL that serves a product image. Change this one line if your image servlet uses another name --%>
<c:set var="imgUrl" value="${ctx}/images/products/" />
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>AH Florist</title>
  <link rel="icon" href="${ctx}/images/logo.png">
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Bodoni+Moda:wght@400;500&family=Inter:wght@300;400;500&family=Jost:wght@300;400;500&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="${ctx}/css/style.css?v=4">
</head>
<body>

  <!-- ================= NAVBAR ================= -->
  <header class="navbar" id="navbar">
    <a href="${ctx}/homepage.jsp" class="logo">
      <img src="${ctx}/images/logo.png" alt="" class="logo-img">
      <span>AH FLORIST</span>
    </a>
    <nav class="nav-links">
      <a href="#home">HOME</a>
      <a href="#testimony">TESTIMONY</a>
      <a href="#about">ABOUT US</a>
      <a href="#faq">FAQ</a>
      <c:choose>
        <c:when test="${anyUser}">
          <a href="${ctx}/LogoutServlet" class="btn btn-dark">LOG OUT</a>
        </c:when>
        <c:otherwise>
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
        </c:otherwise>
      </c:choose>
    </nav>
  </header>

  <main>
    <!-- ================= HERO ================= -->
    <section id="home" class="hero">
      <div class="hero-text">
        <h1>Floral<br>Artistry<br>Passion</h1>
        <a href="#work" class="btn btn-outline">DISCOVER NOW !</a>
      </div>
      <div class="hero-arches">
        <img class="arch arch-small" src="${ctx}/images/bnw_hero.png" alt="Woman smelling a bunch of carnations">
        <img class="arch arch-large" src="${ctx}/images/flower_hero.png" alt="White bouquet on a wooden stool">
      </div>
    </section>

    <section class="band">
      <h2>Discover Your Perfect Bouquet</h2>
      <a href="#work" class="btn btn-light">CHECK OUT OUR WORK</a>
    </section>

    <!-- ================= FEATURED WORK (from the PRODUCT table) ================= -->
    <section id="work" class="featured">
      <div class="section-head">
        <div>
          <h2 class="head-title">Featured Work</h2>
          <p class="head-sub">Handcrafted Design That Tells a Story</p>
        </div>
        <div class="arrows" data-target="#featuredTrack">
          <button type="button" class="arrow" data-dir="-1" aria-label="Previous">&#8592;</button>
          <button type="button" class="arrow" data-dir="1" aria-label="Next">&#8594;</button>
        </div>
      </div>

      <c:choose>
        <c:when test="${empty featured}">
          <p class="empty-note">New bouquets are coming soon. Please check back later.</p>
        </c:when>
        <c:otherwise>
          <div class="track" id="featuredTrack">
            <c:forEach var="p" items="${featured}">
              <figure class="work-card">
                <img src="${imgUrl}${p.prodID}" alt="<c:out value='${p.prodName}'/>">
                <figcaption>
                  <span class="wc-name"><c:out value="${p.prodName}" /></span>
                  <c:choose>
                    <c:when test="${isCustomer}">
                      <a class="wc-cta" href="${ctx}/ProdViewServlet?id=${p.prodID}">View</a>
                    </c:when>
                    <c:otherwise>
                      <a class="wc-cta" href="${ctx}/cust_login.jsp?role=customer" data-login-required="true">View</a>
                    </c:otherwise>
                  </c:choose>
                </figcaption>
              </figure>
            </c:forEach>
          </div>
        </c:otherwise>
      </c:choose>

      <div class="featured-cta">
        <c:choose>
          <c:when test="${isCustomer}">
            <a class="btn btn-dark" href="${ctx}/ShopServlet">View All Bouquets</a>
          </c:when>
          <c:otherwise>
            <a class="btn btn-dark" href="${ctx}/cust_login.jsp?role=customer" data-login-required="true">View All Bouquets</a>
            <p class="cta-hint">Log in to browse our full catalog</p>
          </c:otherwise>
        </c:choose>
      </div>
    </section>

    <!-- ================= TESTIMONY (from the REVIEW table) ================= -->
    <section id="testimony" class="testimony">
      <div class="section-head">
        <h2 class="head-title light">Testimony</h2>
        <div class="arrows light" data-target="#testiTrack">
          <button type="button" class="arrow" data-dir="-1" aria-label="Previous">&#8592;</button>
          <button type="button" class="arrow" data-dir="1" aria-label="Next">&#8594;</button>
        </div>
      </div>

      <c:choose>
        <c:when test="${empty reviews}">
          <p class="empty-note">No reviews yet. Be the first to share your experience after your order.</p>
        </c:when>
        <c:otherwise>
          <div class="track testi-track" id="testiTrack">
            <c:forEach var="r" items="${reviews}" varStatus="st">
              <article class="testi-card${st.index % 2 == 1 ? ' testi-low' : ''}">
                <header>
                  <div class="avatar-letter" aria-hidden="true"><c:out value="${empty r.custName ? '?' : fn:toUpperCase(fn:substring(r.custName, 0, 1))}" /></div>
                  <div>
                    <h3><c:out value="${r.custName}" /></h3>
                    <div class="testi-stars" aria-label="${r.revRating} out of 5 stars"><c:forEach begin="1" end="5" var="i">${i <= r.revRating ? '★' : '☆'}</c:forEach></div>
                  </div>
                </header>
                <p>&ldquo;<c:out value="${r.revText}" />&rdquo;</p>
              </article>
            </c:forEach>
          </div>
        </c:otherwise>
      </c:choose>
    </section>

    <!-- ================= ABOUT US ================= -->
    <section id="about" class="about">
      <img class="about-art" src="${ctx}/images/about_us.png" alt="">
      <div class="about-text">
        <h2 class="head-title light">About Us</h2>
        <p>We are passionate about creating beautiful floral arrangements that bring joy, celebrate special moments, and brighten everyday life. From elegant bouquets and fresh flower baskets to custom floral designs, we carefully craft each arrangement with attention to detail and creativity. Our mission is to help people express their feelings through the beauty of flowers. Whether you're celebrating a birthday, anniversary, graduation, wedding, or simply want to make someone's day special, we're here to provide fresh blooms and exceptional service. At AH Florist, we believe that flowers have the power to connect people, create memories, and spread happiness. Thank you for letting us be a part of your special moments.</p>
        <p><strong>Visit our shop:</strong><br>7, Jalan Lagenda 9, Taman Satu Lagenda, 75400 Melaka</p>
      </div>
    </section>

    <!-- ================= FAQ ================= -->
    <section id="faq" class="faq">
      <div class="faq-box">
        <div class="faq-inner">
          <h2 class="head-title light faq-title">Frequently Asked Questions</h2>

          <label class="faq-search">
            <span class="search-ico" aria-hidden="true"></span>
            <input type="search" id="faqSearch" placeholder="Search" autocomplete="off">
          </label>

          <div class="faq-group">
            <h3>Orders &amp; Deliveries</h3>
            <details class="faq-item"><summary>Do you deliver outside Melaka?</summary><p>Yes, we ship nationwide via postage for a flat rate of RM30. For local delivery within Melaka, the fee is RM15 (Melaka Tengah) or RM25 (Jasin and Alor Gajah).</p></details>
            <details class="faq-item"><summary>How long does delivery take?</summary><p>For local delivery, orders placed before 7 PM can be delivered on the same day, at least 2 hours after ordering. Orders placed after 7 PM are delivered from the next day. Postage needs at least 5 days for Peninsular Malaysia and 8 days for Sabah and Sarawak.</p></details>
            <details class="faq-item"><summary>What time is your delivery?</summary><p>Same-day delivery is from 12 PM to 10 PM. Delivery on other days is from 10 AM to 10 PM.</p></details>
            <details class="faq-item"><summary>Can I choose a delivery date?</summary><p>Yes. For local delivery, you can select both your preferred date and time. For postage, you can select a date only.</p></details>
            <details class="faq-item"><summary>Can I change my delivery address after payment?</summary><p>No, please make sure your address is correct before you pay.</p></details>
            <details class="faq-item"><summary>Can I cancel my order?</summary><p>No, orders cannot be cancelled once they have been placed. Please check your order carefully before paying.</p></details>
            <details class="faq-item"><summary>How can I track my order?</summary><p>Log in and go to Profile, then My Purchase, to see whether your order is Preparing, To Receive or Completed.</p></details>
            <details class="faq-item"><summary>Can I include a message with my order?</summary><p>Yes, you can leave a note in the Message for Seller box at checkout.</p></details>
          </div>

          <div class="faq-group">
            <h3>Payment</h3>
            <details class="faq-item"><summary>What payment methods are accepted?</summary><p>We only accept QR Payment (DuitNow QR) and Credit/Debit Cards at checkout.</p></details>
            <details class="faq-item"><summary>Do you accept Cash on Delivery (COD)?</summary><p>No, all orders must be paid online via QR or card before processing.</p></details>
            <details class="faq-item"><summary>Can I get a refund?</summary><p>No, all payments are non-refundable. Please check your order carefully before paying.</p></details>
          </div>

          <div class="faq-group">
            <h3>Account</h3>
            <details class="faq-item"><summary>Do I need an account to order?</summary><p>Yes, please sign up and log in before placing an order.</p></details>
            <details class="faq-item"><summary>How do I change my password?</summary><p>Log in, open My Profile and use the Change Password section.</p></details>
            <details class="faq-item"><summary>Can I save flowers I like?</summary><p>Yes, tap the heart icon to add them to your Wishlist.</p></details>
            <details class="faq-item"><summary>Can I leave a review?</summary><p>Yes. Once your order is completed, you can rate the product from My Purchase.</p></details>
          </div>

          <div class="faq-group">
            <h3>Product Care</h3>
            <details class="faq-item"><summary>Do you sell artificial flowers?</summary><p>Yes, we offer both fresh and artificial bouquets.</p></details>
            <details class="faq-item"><summary>How do I keep my flowers fresh longer?</summary><p>Trim the stems slightly, change the water every day, and keep the bouquet out of direct sunlight.</p></details>
          </div>

          <p class="faq-empty" id="faqEmpty" hidden>No matching questions found.</p>
        </div>
      </div>
    </section>
  </main>

  <!-- ================= FOOTER ================= -->
  <footer class="footer footer-wide">
    <div class="footer-inner">

      <div class="footer-col">
        <h3>Shop</h3>
        <nav class="footer-nav">
          <a href="#home">Home</a>
          <a href="#work">Services</a>
          <a href="#about">About</a>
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

  <c:if test="${not isCustomer}">
  <dialog class="prompt" id="loginPrompt" aria-labelledby="promptTitle">
    <button type="button" class="prompt-close" data-close aria-label="Close">&times;</button>
    <h3 id="promptTitle">Log in to continue</h3>
    <p>Please log in to browse our full catalog of bouquets.</p>
    <div class="prompt-actions">
      <a class="btn btn-light" href="${ctx}/cust_login.jsp?role=customer">Customer log in</a>
      <a class="btn btn-outline" href="${ctx}/staff_login.jsp?role=staff">Staff log in</a>
    </div>
  </dialog>
  </c:if>

  <script src="${ctx}/js/main.js"></script>
</body>
</html>