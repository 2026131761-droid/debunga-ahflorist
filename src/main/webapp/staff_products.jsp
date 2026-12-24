<%@ page contentType="text/html; charset=UTF-8"
         import="java.util.List, java.net.URLEncoder,model.Product,model.Fresh,model.Artificial" %>
<%!
    private static final int LOW_STOCK = 4;      // 1 to 4 units = Low Stock

    private String stockLabel(int stock) {
        if (stock <= 0) return "Out of Stock";
        if (stock <= LOW_STOCK) return "Low Stock";
        return "In Stock";
    }

    private String stockClass(int stock) {
        if (stock <= 0) return "st-none";
        if (stock <= LOW_STOCK) return "st-low";
        return "st-ok";
    }

    private String price(double p) {
        return String.format("%.2f", p);
    }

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

    @SuppressWarnings("unchecked")
    List<Product> rows = (List<Product>) request.getAttribute("rows");
    if (rows == null) {                              // opened directly, not through ProductMgmtServlet
        response.sendRedirect("ProductMgmtServlet");
        return;
    }

    String type = (String) request.getAttribute("type");
    String q    = (String) request.getAttribute("q");
    int pageNo  = (Integer) request.getAttribute("page");
    int pages   = (Integer) request.getAttribute("pages");
    int total   = (Integer) request.getAttribute("total");
    int size    = (Integer) request.getAttribute("pageSize");

    String flashOk  = (String) session.getAttribute("flashOk");
    String flashErr = (String) session.getAttribute("flashErr");
    session.removeAttribute("flashOk");
    session.removeAttribute("flashErr");

    String qParam = URLEncoder.encode(q, "UTF-8");

    // StaffLoginServlet stores "admin" or "staff" in subRole
    boolean isAdmin = "admin".equals(session.getAttribute("subRole"));

    String activePage = "products";                  // used by the sidebar
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Product Management - AH Florist</title>
    <link rel="stylesheet" href="css/staff.css">
    <style>
        .btn-addproduct { margin-left: auto; background: #3d3d2f; color: #fff; border: none; border-radius: 8px;
                          padding: 9px 20px; font-size: var(--fs-body); cursor: pointer; letter-spacing: .3px; }
        .btn-addproduct:hover { background: #4a4f2a; }

        /* This table is a little tighter than the others */
        .tablebox table { min-width: 880px; }
        .tablebox thead th { padding: 13px 12px; }
        .tablebox tbody td { padding: 12px; }

        .pcell { display: flex; align-items: center; gap: 10px; min-width: 190px; }
        .thumb { width: 40px; height: 52px; background: #e4e4e4; flex-shrink: 0; border-radius: 3px; overflow: hidden; }
        .thumb img { width: 100%; height: 100%; object-fit: cover; display: block; }
        .pname { font-size: var(--fs-body); color: #333; }
        .pdesc { font-size: var(--fs-small); color: #888; max-width: 190px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; margin-top: 2px; }

        .st-ok   { color: #4a7c3a; }
        .st-low  { color: #c47a1d; }
        .st-none { color: #d02020; }
        .st-disc { color: #888; }
        .st-ok, .st-low, .st-none, .st-disc { white-space: nowrap; }

        .actions { display: flex; gap: 6px; flex-wrap: nowrap; }
        .btn { font-size: var(--fs-small); padding: 5px 11px; border-radius: 12px; border: none; cursor: pointer; font-family: inherit; white-space: nowrap; }
        .btn-restock { background: #e8dfae; color: #6a5a1a; }
        .btn-edit    { background: #3d3d2f; color: #fff; }
        .btn:hover { filter: brightness(.95); }

        /* Add / edit dialog is wider here */
        .mbox { max-width: 560px; }
        .grid2 { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
        @media (max-width: 560px) { .grid2 { grid-template-columns: 1fr; } }
    </style>
</head>
<body class="staff">

<%@ include file="/WEB-INF/jspf/staff_header.jspf" %>

        <h1 class="pagetitle">Product Management</h1>

        <div class="tabs">
            <a class="tab <%= "all".equals(type) ? "active" : "" %>"        href="ProductMgmtServlet?type=all&q=<%= qParam %>">All</a>
            <a class="tab <%= "fresh".equals(type) ? "active" : "" %>"      href="ProductMgmtServlet?type=fresh&q=<%= qParam %>">Fresh</a>
            <a class="tab <%= "artificial".equals(type) ? "active" : "" %>" href="ProductMgmtServlet?type=artificial&q=<%= qParam %>">Artificial</a>

            <button type="button" class="btn-addproduct" id="btnAdd">+ Add Product</button>
        </div>

        <% if (flashOk != null)  { %><div class="msg ok"><%= esc(flashOk) %></div><% } %>
        <% if (flashErr != null) { %><div class="msg err"><%= esc(flashErr) %></div><% } %>

        <div id="results">
        <% if (!q.isEmpty()) { %>
            <div style="font-size:12px;color:#666;margin-bottom:10px">
                <%= total %> result<%= total == 1 ? "" : "s" %> for "<%= esc(q) %>"
                <a class="clear" href="ProductMgmtServlet?type=<%= type %>">Clear search</a>
            </div>
        <% } %>

        <div class="tablebox">
            <table>
                <thead>
                    <tr>
                        <th>Product ID</th>
                        <th>Product</th>
                        <th>Category</th>
                        <th>Price (RM)</th>
                        <th>Size</th>
                        <th>Colour</th>
                        <th>Stock</th>
                        <th>Status</th>
                        <th>Action</th>
                    </tr>
                </thead>
                <tbody>
                <% for (Product p : rows) {
                       boolean disc = "Discontinued".equals(p.getProdStatus());
                       String img = p.getProdImage();
                       String ftype = (p instanceof Fresh) ? ((Fresh) p).getFreshType() : "";
                       String mat   = (p instanceof Artificial) ? ((Artificial) p).getArtMaterial() : ""; %>
                    <tr>
                        <td><%= esc(p.getProdID()) %></td>
                        <td>
                            <div class="pcell">
                                <div class="thumb">
                                    <% if (img != null && !img.trim().isEmpty()) { %>
                                        <img src="images/products/<%= esc(img) %>" alt="<%= esc(p.getProdName()) %>">
                                    <% } %>
                                </div>
                                <div>
                                    <div class="pname"><%= esc(p.getProdName()) %></div>
                                    <div class="pdesc" title="<%= esc(p.getProdDescription()) %>"><%= esc(dash(p.getProdDescription())) %></div>
                                </div>
                            </div>
                        </td>
                        <td><%= esc(p.getProdCategory()) %></td>
                        <td><%= price(p.getProdPrice()) %></td>
                        <td><%= esc(dash(p.getProdSize())) %></td>
                        <td><%= esc(dash(p.getProdColour())) %></td>
                        <td><%= p.getProdStock() %></td>
                        <td class="<%= disc ? "st-disc" : stockClass(p.getProdStock()) %>"><%= disc ? "Discontinued" : stockLabel(p.getProdStock()) %></td>
                        <td>
                            <div class="actions">
                                <button type="button" class="btn btn-restock act-restock"
                                        data-id="<%= esc(p.getProdID()) %>" data-name="<%= esc(p.getProdName()) %>">Restock</button>
                                <button type="button" class="btn btn-edit act-edit"
                                        data-id="<%= esc(p.getProdID()) %>"
                                        data-name="<%= esc(p.getProdName()) %>"
                                        data-category="<%= esc(p.getProdCategory()) %>"
                                        data-price="<%= price(p.getProdPrice()) %>"
                                        data-stock="<%= p.getProdStock() %>"
                                        data-size="<%= esc(p.getProdSize()) %>"
                                        data-colour="<%= esc(p.getProdColour()) %>"
                                        data-desc="<%= esc(p.getProdDescription()) %>"
                                        data-hasimage="<%= (img != null && !img.trim().isEmpty()) ? "1" : "0" %>"
                                        data-ftype="<%= esc(ftype) %>"
                                        data-mat="<%= esc(mat) %>"
                                        data-disc="<%= disc ? "1" : "0" %>">Edit</button>
                            </div>
                        </td>
                    </tr>
                <% } %>
                </tbody>
            </table>

            <% if (rows.isEmpty()) { %>
                <div class="empty"><%= q.isEmpty() ? "No products yet. Use the + Add Product button to add one." : "No products match your search." %></div>
            <% } %>
        </div>

        <% if (total > 0) {
               int from = (pageNo - 1) * size + 1;
               int to = Math.min(pageNo * size, total); %>
            <div class="pager">
                <span>Showing <%= from %>&ndash;<%= to %> of <%= total %></span>
                <span>
                    <% if (pageNo > 1) { %>
                        <a href="ProductMgmtServlet?type=<%= type %>&q=<%= qParam %>&page=<%= pageNo - 1 %>">&larr; Previous</a>
                    <% } else { %>
                        <span class="off">&larr; Previous</span>
                    <% } %>
                    &nbsp;Page <%= pageNo %> of <%= pages %>&nbsp;
                    <% if (pageNo < pages) { %>
                        <a href="ProductMgmtServlet?type=<%= type %>&q=<%= qParam %>&page=<%= pageNo + 1 %>">Next &rarr;</a>
                    <% } else { %>
                        <span class="off">Next &rarr;</span>
                    <% } %>
                </span>
            </div>
        <% } %>
        </div>

        <!-- Hidden form for Restock -->
        <form id="restockForm" action="ProductMgmtServlet" method="post" style="display:none">
            <input type="hidden" name="act" value="restock">
            <input type="hidden" name="prodID" id="rsID">
            <input type="hidden" name="qty" id="rsQty">
            <input type="hidden" name="type" value="<%= type %>">
            <input type="hidden" name="q" value="<%= esc(q) %>">
            <input type="hidden" name="page" value="<%= pageNo %>">
        </form>
        <!-- Discontinue popup: styled by js/logout.js, so it matches the logout popup -->
        <div class="lo-overlay" id="cfModal">
            <div class="lo-box">
                <h3>AH FLORIST</h3>
                <p id="cfText"></p>
                <div class="lo-btns">
                    <button type="button" class="lo-no" id="cfCancel">Cancel</button>
                    <button type="button" class="lo-yes" id="cfOk">Discontinue</button>
                </div>
            </div>
        </div>

        <!-- Add / edit dialog -->
        <div class="modal" id="pmodal">
            <div class="mbox">
                <h2 id="mTitle">Add Product</h2>

                <form id="pform" action="ProductMgmtServlet" method="post" enctype="multipart/form-data">
                    <input type="hidden" name="act" id="fAct" value="add">
                    <input type="hidden" name="prodID" id="fID" value="">
                    <input type="hidden" name="type" value="<%= type %>">
                    <input type="hidden" name="q" value="<%= esc(q) %>">
                    <input type="hidden" name="page" value="<%= pageNo %>">

                    <div class="fld">
                        <label for="fName">Name</label>
                        <input type="text" id="fName" name="name" maxlength="100" required>
                    </div>

                    <div class="grid2">
                        <div class="fld">
                            <label for="fCategory">Category</label>
                            <select id="fCategory" name="category">
                                <option value="Fresh">Fresh</option>
                                <option value="Artificial">Artificial</option>
                            </select>
                            <small id="fCatNote" style="display:none">Category cannot be changed after the product is created.</small>
                        </div>
                        <div class="fld">
                            <label for="fSize">Size</label>
                            <select id="fSize" name="size">
                                <option value="">-</option>
                                <option>Small</option>
                                <option>Medium</option>
                                <option>Large</option>
                            </select>
                        </div>
                    </div>

                    <div class="grid2">
                        <div class="fld">
                            <label for="fPrice">Price (RM)</label>
                            <input type="number" id="fPrice" name="price" min="0" max="99999999" step="0.01" required>
                        </div>
                        <div class="fld">
                            <label for="fStock">Stock</label>
                            <input type="number" id="fStock" name="stock" min="0" max="999999" step="1" value="0" required>
                        </div>
                    </div>

                    <div class="fld">
                        <label for="fColour">Colour</label>
                        <input type="text" id="fColour" name="colour" maxlength="30" placeholder="e.g. Pink, White, Mixed">
                    </div>

                    <div id="freshFields">
                        <div class="fld">
                            <label for="fFType">Flower type</label>
                            <input type="text" id="fFType" name="freshType" maxlength="50" placeholder="e.g. Rose, Tulip, Lily">
                        </div>
                    </div>

                    <div id="artFields" style="display:none">
                        <div class="fld">
                            <label for="fMat">Material</label>
                            <input type="text" id="fMat" name="artMaterial" maxlength="50" placeholder="e.g. Silk, Foam">
                        </div>
                    </div>

                    <div class="fld">
                        <label for="fDesc">Description</label>
                        <textarea id="fDesc" name="description" maxlength="255"></textarea>
                    </div>

                    <div class="fld">
                        <label for="fImage">Image</label>
                        <input type="file" id="fImage" name="image" accept="image/jpeg,image/png,image/gif,image/webp">
                        <small id="fImageNote">JPG, PNG, GIF or WEBP, up to 5 MB.</small>
                    </div>

                    <% if (isAdmin) { %>
                    <div class="fld" id="statusField">
                        <label for="fStatus">Status</label>
                        <select id="fStatus" name="prodStatus">
                            <option value="Active">Active (follows stock)</option>
                            <option value="Discontinued">Discontinued</option>
                        </select>
                        <small>A discontinued product is hidden from customers.</small>
                    </div>
                    <% } %>

                    <div class="mactions">
                        <button type="button" class="mbtn cancel" id="btnCancel">Cancel</button>
                        <button type="submit" class="mbtn save">Save</button>
                    </div>
                </form>
            </div>
        </div>

<%@ include file="/WEB-INF/jspf/staff_footer.jspf" %>

<script>
(function () {
    var modal = document.getElementById('pmodal');
    var form = document.getElementById('pform');
    var $ = function (id) { return document.getElementById(id); };

    var oldDisc = false;                                // was the product already discontinued?

    function syncCategory() {
        var art = $('fCategory').value === 'Artificial';
        $('freshFields').style.display = art ? 'none' : 'block';
        $('artFields').style.display = art ? 'block' : 'none';
    }

    function openAdd() {
        form.reset();
        $('mTitle').textContent = 'Add Product';
        $('fAct').value = 'add';
        $('fID').value = '';
        oldDisc = false;
        if ($('statusField')) $('statusField').style.display = 'none';
        $('fCategory').disabled = false;
        $('fCatNote').style.display = 'none';
        $('fImageNote').textContent = 'JPG, PNG, GIF or WEBP, up to 5 MB.';
        syncCategory();
        modal.classList.add('show');
        $('fName').focus();
    }

    function openEdit(b) {
        form.reset();
        var d = b.dataset;
        $('mTitle').textContent = 'Edit Product ' + d.id;
        $('fAct').value = 'edit';
        $('fID').value = d.id;
        $('fName').value = d.name;
        $('fCategory').value = d.category;
        $('fCategory').disabled = true;                 // category cannot change
        $('fCatNote').style.display = 'block';
        $('fSize').value = d.size || '';
        $('fPrice').value = d.price;
        $('fStock').value = d.stock;
        $('fColour').value = d.colour || '';
        $('fFType').value = d.ftype || '';
        $('fMat').value = d.mat || '';
        $('fDesc').value = d.desc || '';
        oldDisc = d.disc === '1';
        if ($('statusField')) {                         // admin only
            $('statusField').style.display = 'block';
            $('fStatus').value = oldDisc ? 'Discontinued' : 'Active';
        }
        $('fImageNote').textContent = d.hasimage === '1'
            ? 'This product already has an image. Choose a new file only if you want to replace it.'
            : 'No image yet. JPG, PNG, GIF or WEBP, up to 5 MB.';
        syncCategory();
        modal.classList.add('show');
        $('fName').focus();
    }

    function closeModal() { modal.classList.remove('show'); }

    $('btnAdd').addEventListener('click', openAdd);
    $('btnCancel').addEventListener('click', closeModal);
    $('fCategory').addEventListener('change', syncCategory);
    modal.addEventListener('click', function (e) { if (e.target === modal) closeModal(); });
    document.addEventListener('keydown', function (e) {
        if (e.key !== 'Escape') return;
        if ($('cfModal').classList.contains('show')) { $('cfModal').classList.remove('show'); return; }
        closeModal();
    });

    // Quick check of the image size before uploading
    $('fImage').addEventListener('change', function () {
        var f = this.files[0];
        if (f && f.size > 5 * 1024 * 1024) {
            alert('Image must be 5 MB or smaller.');
            this.value = '';
        }
    });

    // Edit dan Restock masih berfungsi lepas live search tukar isi table
    $('results').addEventListener('click', function (e) {
        var edit = e.target.closest('.act-edit');
        if (edit) { openEdit(edit); return; }

        var b = e.target.closest('.act-restock');
        if (!b) return;
        var v = prompt('How many units do you want to add to "' + b.dataset.name + '"?', '10');
        if (v === null) return;
        var n = parseInt(v, 10);
        if (isNaN(n) || n < 1) { alert('Please enter a whole number of 1 or more.'); return; }
        $('rsID').value = b.dataset.id;
        $('rsQty').value = n;
        $('restockForm').submit();
    });

    // Confirm before discontinuing
    var cf = $('cfModal');
    function closeConfirm() { cf.classList.remove('show'); }

    form.addEventListener('submit', function (e) {
        var st = $('fStatus');
        if ($('fAct').value !== 'edit' || !st || st.value !== 'Discontinued' || oldDisc) return;
        e.preventDefault();
        $('cfText').textContent = 'Are you sure you want to discontinue "' + $('fName').value + '" (' + $('fID').value + ')?';
        cf.classList.add('show');
        $('cfCancel').focus();
    });

    $('cfCancel').addEventListener('click', closeConfirm);
    $('cfOk').addEventListener('click', function () { form.submit(); });
    cf.addEventListener('click', function (e) { if (e.target === cf) closeConfirm(); });

    // Cari terus masa user tengah taip
    var box = document.querySelector('input[name="q"]:not([type="hidden"])');
    var timer = null;
    var latest = 0;

    function liveSearch() {
        var text = box.value.trim();
        var mine = ++latest;
        var url = 'ProductMgmtServlet?type=<%= type %>&q=' + encodeURIComponent(text);

        fetch(url)
            .then(function (r) { return r.text(); })
            .then(function (html) {
                if (mine !== latest) return;          // jawapan lama, abaikan
                var doc = new DOMParser().parseFromString(html, 'text/html');
                var fresh = doc.getElementById('results');
                if (!fresh) { window.location.href = url; return; }

                $('results').innerHTML = fresh.innerHTML;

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
            timer = setTimeout(liveSearch, 250);
        });
        if (box.form) {
            box.form.addEventListener('submit', function (e) {
                e.preventDefault();
                clearTimeout(timer);
                liveSearch();
            });
        }
    }
})();
</script>
    <script src="js/logout.js"></script>
</body>
</html>