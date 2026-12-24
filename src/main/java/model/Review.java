package model;

import java.util.Date;

public class Review {

    private String revID;
    private String revText;
    private int revRating;
    private Date revDate;
    private String custID;
    private String custName;     // dari table customer
    private String prodID;
    private boolean verified;    // pernah beli produk ni (order Completed/Delivered)

    public Review() {}

    public String getRevID() { return revID; }
    public void setRevID(String revID) { this.revID = revID; }

    public String getRevText() { return revText; }
    public void setRevText(String revText) { this.revText = revText; }

    public int getRevRating() { return revRating; }
    public void setRevRating(int revRating) { this.revRating = revRating; }

    public Date getRevDate() { return revDate; }
    public void setRevDate(Date revDate) { this.revDate = revDate; }

    public String getCustID() { return custID; }
    public void setCustID(String custID) { this.custID = custID; }

    public String getCustName() { return custName; }
    public void setCustName(String custName) { this.custName = custName; }

    public String getProdID() { return prodID; }
    public void setProdID(String prodID) { this.prodID = prodID; }

    public boolean isVerified() { return verified; }
    public void setVerified(boolean verified) { this.verified = verified; }
}