package model;

import java.util.ArrayList;
import java.util.List;

// One row in the staff order table
public class OrderRow {

    private String orderID;
    private String custName;
    private java.sql.Date reqDate;
    private String reqTime;
    private String status;
    private List<OrderLine> lines = new ArrayList<>();

    // Payment details (null when the order has no payment record)
    private String payMethod;
    private String payStatus;
    private String payReference;
    private double payAmount;

    public OrderRow() {}

    public String getOrderID() { return orderID; }
    public void setOrderID(String orderID) { this.orderID = orderID; }

    public String getCustName() { return custName; }
    public void setCustName(String custName) { this.custName = custName; }

    public java.sql.Date getReqDate() { return reqDate; }
    public void setReqDate(java.sql.Date reqDate) { this.reqDate = reqDate; }

    public String getReqTime() { return reqTime; }
    public void setReqTime(String reqTime) { this.reqTime = reqTime; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public List<OrderLine> getLines() { return lines; }
    public void setLines(List<OrderLine> lines) { this.lines = lines; }

    public String getPayMethod() { return payMethod; }
    public void setPayMethod(String payMethod) { this.payMethod = payMethod; }

    public String getPayStatus() { return payStatus; }
    public void setPayStatus(String payStatus) { this.payStatus = payStatus; }

    public String getPayReference() { return payReference; }
    public void setPayReference(String payReference) { this.payReference = payReference; }

    public double getPayAmount() { return payAmount; }
    public void setPayAmount(double payAmount) { this.payAmount = payAmount; }
}