package servlet;

import java.io.IOException;
import java.sql.SQLException;

import dao.ReviewDAO;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

@WebServlet("/ReviewServlet")
public class ReviewServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private final ReviewDAO reviewDAO = new ReviewDAO();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.sendRedirect("ShopServlet");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession(false);
        if (session == null || !"customer".equals(session.getAttribute("userRole"))) {
            response.sendRedirect("cust_login.jsp");
            return;
        }

        String prodID  = request.getParameter("prodID");
        String orderID = request.getParameter("orderID");
        String text    = request.getParameter("text");
        text = (text == null) ? "" : text.trim();

        if (prodID == null || prodID.trim().isEmpty()) {
            response.sendRedirect("ShopServlet");
            return;
        }
        prodID = prodID.trim();
        String back = "ProdViewServlet?id=" + prodID;

        int rating;
        try {
            rating = Integer.parseInt(request.getParameter("rating"));
        } catch (NumberFormatException e) {
            rating = 0;
        }

        if (rating < 1 || rating > 5) {
            response.sendRedirect(back + "&err=rating");
            return;
        }
        if (text.isEmpty() || text.length() > 500) {
            response.sendRedirect(back + "&err=text");
            return;
        }
        if (orderID == null || orderID.trim().isEmpty()) {
            response.sendRedirect(back + "&err=notallowed");
            return;
        }
        orderID = orderID.trim();

        try {
            // The order must belong to this customer, be delivered, contain the product and not be reviewed yet
            String allowed = reviewDAO.findReviewableOrder((String) session.getAttribute("userID"), prodID, orderID);
            if (allowed == null) {
                response.sendRedirect(back + "&err=notallowed");
                return;
            }

            reviewDAO.add(allowed, prodID, rating, text);
            response.sendRedirect(back + "&reviewed=1");

        } catch (SQLException e) {
            e.printStackTrace();
            // ORA-00001: the same purchase was reviewed twice (double click)
            response.sendRedirect(back + (e.getErrorCode() == 1 ? "&err=notallowed" : "&err=db"));
        }
    }
}