package model;

public class Product {

    private String prodID;
    private String prodName;
    private String prodCategory;     // Fresh / Artificial
    private double prodPrice;
    private int prodStock;
    private String prodSize;
    private String prodStatus;
    private String prodDescription;
    private String prodImage;

    public Product() {}

    public String getProdID() { return prodID; }
    public void setProdID(String prodID) { this.prodID = prodID; }

    public String getProdName() { return prodName; }
    public void setProdName(String prodName) { this.prodName = prodName; }

    public String getProdCategory() { return prodCategory; }
    public void setProdCategory(String prodCategory) { this.prodCategory = prodCategory; }

    public double getProdPrice() { return prodPrice; }
    public void setProdPrice(double prodPrice) { this.prodPrice = prodPrice; }

    public int getProdStock() { return prodStock; }
    public void setProdStock(int prodStock) { this.prodStock = prodStock; }

    public String getProdSize() { return prodSize; }
    public void setProdSize(String prodSize) { this.prodSize = prodSize; }

    public String getProdStatus() { return prodStatus; }
    public void setProdStatus(String prodStatus) { this.prodStatus = prodStatus; }

    public String getProdDescription() { return prodDescription; }
    public void setProdDescription(String prodDescription) { this.prodDescription = prodDescription; }

    public String getProdImage() { return prodImage; }
    public void setProdImage(String prodImage) { this.prodImage = prodImage; }
    
    private String prodColour;

    public String getProdColour() { return prodColour; }
    public void setProdColour(String prodColour) { this.prodColour = prodColour; }
}