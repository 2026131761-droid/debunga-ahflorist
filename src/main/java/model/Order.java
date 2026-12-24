package model;

import java.util.Date;
import java.util.ArrayList;
import java.util.List;

public class Order {

    private String orderID;
    private Date orderDate;
    private java.sql.Date reqDate;
    private String reqTime;
    private Date deliveredAt;
    private String details;
    private int quantity;
    private double total;
    private String status;
    private String payID;
    private String custID;
    private String staffID;

    // Untuk paparan lepas Check Out (bukan column dalam table Orders)
    private String payMethod;
    private String payReference;
    private String custAddress;          // alamat customer (untuk paparan My Purchase)
    private List<OrderLine> lines = new ArrayList<>();

    public Order() {}

    public String getOrderID() { return orderID; }
    public void setOrderID(String orderID) { this.orderID = orderID; }

    public Date getOrderDate() { return orderDate; }
    public void setOrderDate(Date orderDate) { this.orderDate = orderDate; }

    public java.sql.Date getReqDate() { return reqDate; }
    public void setReqDate(java.sql.Date reqDate) { this.reqDate = reqDate; }

    public String getReqTime() { return reqTime; }
    public void setReqTime(String reqTime) { this.reqTime = reqTime; }

    public Date getDeliveredAt() { return deliveredAt; }
    public void setDeliveredAt(Date deliveredAt) { this.deliveredAt = deliveredAt; }

    public String getDetails() { return details; }
    public void setDetails(String details) { this.details = details; }

    public int getQuantity() { return quantity; }
    public void setQuantity(int quantity) { this.quantity = quantity; }

    public double getTotal() { return total; }
    public void setTotal(double total) { this.total = total; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public String getPayID() { return payID; }
    public void setPayID(String payID) { this.payID = payID; }

    public String getCustID() { return custID; }
    public void setCustID(String custID) { this.custID = custID; }

    public String getStaffID() { return staffID; }
    public void setStaffID(String staffID) { this.staffID = staffID; }

    public String getPayMethod() { return payMethod; }
    public void setPayMethod(String payMethod) { this.payMethod = payMethod; }

    public String getPayReference() { return payReference; }
    public void setPayReference(String payReference) { this.payReference = payReference; }

    public String getCustAddress() { return custAddress; }
    public void setCustAddress(String custAddress) { this.custAddress = custAddress; }

    public List<OrderLine> getLines() { return lines; }
    public void setLines(List<OrderLine> lines) { this.lines = lines; }
}