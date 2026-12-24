package model;

public class Customer {

    private String custID;
    private String custUsername;
    private String custPassword;
    private String custEmail;
    private String custName;
    private String custNumHP;
    private String custAddress;

    public Customer() {}

    public String getCustID() { return custID; }
    public void setCustID(String custID) { this.custID = custID; }

    public String getCustUsername() { return custUsername; }
    public void setCustUsername(String custUsername) { this.custUsername = custUsername; }

    public String getCustPassword() { return custPassword; }
    public void setCustPassword(String custPassword) { this.custPassword = custPassword; }

    public String getCustEmail() { return custEmail; }
    public void setCustEmail(String custEmail) { this.custEmail = custEmail; }

    public String getCustName() { return custName; }
    public void setCustName(String custName) { this.custName = custName; }

    public String getCustNumHP() { return custNumHP; }
    public void setCustNumHP(String custNumHP) { this.custNumHP = custNumHP; }

    public String getCustAddress() { return custAddress; }
    public void setCustAddress(String custAddress) { this.custAddress = custAddress; }
}