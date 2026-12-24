package model;

public class OrderLine {

    private String prodID;
    private String prodName;
    private String prodImage;
    private int quantity;
    private double price;          // harga seunit (dari table Product)
    private boolean reviewed;

    public OrderLine() {}

    public String getProdID() { return prodID; }
    public void setProdID(String prodID) { this.prodID = prodID; }

    public String getProdName() { return prodName; }
    public void setProdName(String prodName) { this.prodName = prodName; }

    public String getProdImage() { return prodImage; }
    public void setProdImage(String prodImage) { this.prodImage = prodImage; }

    public int getQuantity() { return quantity; }
    public void setQuantity(int quantity) { this.quantity = quantity; }

    public double getPrice() { return price; }
    public void setPrice(double price) { this.price = price; }

    public boolean isReviewed() { return reviewed; }
    public void setReviewed(boolean reviewed) { this.reviewed = reviewed; }
}