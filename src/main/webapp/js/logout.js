(function () {
    // CSS modal
    var style = document.createElement('style');
    style.textContent =
        '.lo-overlay{position:fixed;inset:0;background:rgba(0,0,0,.45);display:none;' +
        'align-items:center;justify-content:center;z-index:9999;}' +
        '.lo-overlay.show{display:flex;}' +
        '.lo-box{background:#fff;border-radius:14px;padding:30px 34px;width:320px;text-align:center;' +
        'box-shadow:0 6px 24px rgba(0,0,0,.2);font-family:"Segoe UI",Arial,sans-serif;color:#3d3d2f;}' +
        '.lo-box h3{margin:0 0 8px;font-family:Georgia,serif;font-weight:400;letter-spacing:1px;color:#7a6e45;font-size:18px;}' +
        '.lo-box p{margin:0 0 22px;font-size:13px;color:#555;}' +
        '.lo-btns{display:flex;gap:10px;justify-content:center;}' +
        '.lo-btns a,.lo-btns button{padding:9px 24px;border-radius:6px;font-size:12px;cursor:pointer;' +
        'text-decoration:none;border:1px solid transparent;font-family:inherit;}' +
        '.lo-yes{background:#3d3d2f;color:#fff;}' +
        '.lo-no{background:#a9b08a;color:#3d3d2f;border-color:#8f9770;}' +
        // Warna untuk customer sahaja (body class="cust")
        'body.cust .lo-btns .lo-yes{background:linear-gradient(90deg,#8b8756,#3f4228);color:#fff;border-radius:30px;}' +
        'body.cust .lo-btns .lo-no{background:#eeeee4;color:#3f4228;border-color:#c9c7a8;border-radius:30px;}';
    document.head.appendChild(style);

    // HTML modal
    var overlay = document.createElement('div');
    overlay.className = 'lo-overlay';
    overlay.innerHTML =
        '<div class="lo-box">' +
        '<h3>AH FLORIST</h3>' +
        '<p>Are you sure you want to log out?</p>' +
        '<div class="lo-btns">' +
        '<button type="button" class="lo-no">Cancel</button>' +
        '<a class="lo-yes" href="LogoutServlet">Log out</a>' +
        '</div></div>';
    document.body.appendChild(overlay);

    var cancelBtn = overlay.querySelector('.lo-no');
    cancelBtn.addEventListener('click', function () { overlay.classList.remove('show'); });
    overlay.addEventListener('click', function (e) {
        if (e.target === overlay) overlay.classList.remove('show');
    });
    document.addEventListener('keydown', function (e) {
        if (e.key === 'Escape') overlay.classList.remove('show');
    });

    // Tangkap semua link logout
    document.addEventListener('click', function (e) {
        var link = e.target.closest('a[href^="LogoutServlet"]');
        if (link && !link.classList.contains('lo-yes')) {
            e.preventDefault();
            overlay.classList.add('show');
        }
    });
})();