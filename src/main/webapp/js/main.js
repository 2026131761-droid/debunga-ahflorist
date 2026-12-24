(function () {
  // ---------- Navbar: turns solid once you scroll past the hero ----------
  var nav = document.getElementById('navbar');
  function onScroll() { nav.classList.toggle('scrolled', window.scrollY > 40); }
  window.addEventListener('scroll', onScroll, { passive: true });
  onScroll();

  // ---------- Carousel arrows (Featured Work & Testimony) ----------
  function stepOf(track) {
    var cs = getComputedStyle(track);
    var gap = parseFloat(cs.columnGap || cs.gap) || 0;
    var card = track.firstElementChild;
    return card ? card.offsetWidth + gap : 300;
  }
  document.querySelectorAll('.arrows').forEach(function (box) {
    var track = document.querySelector(box.dataset.target);
    if (!track) return;
    var prev = box.querySelector('[data-dir="-1"]');
    var next = box.querySelector('[data-dir="1"]');
    function updateArrows() {                       // fade the arrow when you reach the start / end
      var max = track.scrollWidth - track.clientWidth;
      if (prev) prev.disabled = track.scrollLeft <= 2;
      if (next) next.disabled = track.scrollLeft >= max - 2;
    }
    box.querySelectorAll('.arrow').forEach(function (btn) {
      btn.addEventListener('click', function () {
        track.scrollBy({ left: stepOf(track) * Number(btn.dataset.dir), behavior: 'smooth' });
      });
    });
    track.addEventListener('scroll', updateArrows, { passive: true });
    window.addEventListener('resize', updateArrows);
    updateArrows();
  });

  // ---------- Underline the menu item for the section currently in view ----------
  var spy = [
    { id: 'home',      link: '#home' },
    { id: 'work',      link: '#home' },       // Featured Work still counts as "Home"
    { id: 'testimony', link: '#testimony' },
    { id: 'about',     link: '#about' },
    { id: 'faq',       link: '#faq' }
  ];
  var navLinks = [].slice.call(document.querySelectorAll('.nav-links a[href^="#"]'));
  var ticking = false;
  function updateSpy() {
    ticking = false;
    var line = window.innerHeight * 0.4;     // reference line at 40% from the top of the screen
    var current = spy[0].link;
    spy.forEach(function (s) {
      var el = document.getElementById(s.id);
      if (el && el.getBoundingClientRect().top <= line) current = s.link;
    });
    if (window.innerHeight + window.scrollY >= document.documentElement.scrollHeight - 4) {
      current = spy[spy.length - 1].link;    // bottom of the page = FAQ
    }
    navLinks.forEach(function (a) {
      var on = a.getAttribute('href') === current;
      a.classList.toggle('active', on);
      if (on) a.setAttribute('aria-current', 'location'); else a.removeAttribute('aria-current');
    });
  }
  function requestSpy() { if (!ticking) { ticking = true; requestAnimationFrame(updateSpy); } }
  window.addEventListener('scroll', requestSpy, { passive: true });
  window.addEventListener('resize', requestSpy);
  updateSpy();

  // ---------- Dropdown LOG IN (Customer / Staff) ----------
  var loginBtn = document.getElementById('loginBtn');
  var loginMenu = document.getElementById('loginDropdown');
  if (loginBtn && loginMenu) {
    function setMenu(open) {
      loginMenu.classList.toggle('open', open);
      loginBtn.setAttribute('aria-expanded', open ? 'true' : 'false');
    }
    loginBtn.addEventListener('click', function (e) {
      e.stopPropagation();
      setMenu(!loginMenu.classList.contains('open'));
    });
    document.addEventListener('click', function (e) {
      if (!loginMenu.contains(e.target) && e.target !== loginBtn) setMenu(false);
    });
    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && loginMenu.classList.contains('open')) { setMenu(false); loginBtn.focus(); }
    });
    window.addEventListener('scroll', function () { setMenu(false); }, { passive: true });
  }

  // ---------- "View" / "View All Bouquets": ask visitors to log in first ----------
  var prompt = document.getElementById('loginPrompt');
  if (prompt && typeof prompt.showModal === 'function') {
    document.addEventListener('click', function (e) {
      var link = e.target.closest('[data-login-required="true"]');
      if (link) { e.preventDefault(); prompt.showModal(); }
    });
    prompt.addEventListener('click', function (e) {
      if (e.target.hasAttribute('data-close')) { prompt.close(); return; }
      var r = prompt.getBoundingClientRect();           // click outside the box = on the blurred backdrop
      var outside = e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom;
      if (e.target === prompt && outside) prompt.close();
    });
  }

  // ---------- FAQ search ----------
  var input = document.getElementById('faqSearch');
  var empty = document.getElementById('faqEmpty');
  if (input) {
    input.addEventListener('input', function () {
      var q = input.value.trim().toLowerCase();
      var shown = 0;
      document.querySelectorAll('.faq-group').forEach(function (group) {
        var groupShown = 0;
        group.querySelectorAll('.faq-item').forEach(function (item) {
          var match = !q || item.textContent.toLowerCase().indexOf(q) !== -1;
          item.hidden = !match;
          if (match) groupShown++;
        });
        group.hidden = groupShown === 0;
        shown += groupShown;
      });
      empty.hidden = shown !== 0; 
    });
  }
})();