package model;

import java.sql.Date;

public class Staff {

    private String staffID;
    private String staffRole;      // admin / staff
    private String staffUsername;
    private String staffPassword;
    private String staffName;
    private String staffEmail;
    private String staffNumHP;
    private String staffAddress;
    private Date staffDate;
    private String staffStatus;   // Active / Inactive
    private String supID;          // sv
    private String supName;

    public Staff() {}

    public String getStaffID() { return staffID; }
    public void setStaffID(String staffID) { this.staffID = staffID; }

    public String getStaffRole() { return staffRole; }
    public void setStaffRole(String staffRole) { this.staffRole = staffRole; }

    public String getStaffUsername() { return staffUsername; }
    public void setStaffUsername(String staffUsername) { this.staffUsername = staffUsername; }

    public String getStaffPassword() { return staffPassword; }
    public void setStaffPassword(String staffPassword) { this.staffPassword = staffPassword; }

    public String getStaffName() { return staffName; }
    public void setStaffName(String staffName) { this.staffName = staffName; }

    public String getStaffEmail() { return staffEmail; }
    public void setStaffEmail(String staffEmail) { this.staffEmail = staffEmail; }

    public String getStaffNumHP() { return staffNumHP; }
    public void setStaffNumHP(String staffNumHP) { this.staffNumHP = staffNumHP; }

    public String getStaffAddress() { return staffAddress; }
    public void setStaffAddress(String staffAddress) { this.staffAddress = staffAddress; }

    public Date getStaffDate() { return staffDate; }
    public void setStaffDate(Date staffDate) { this.staffDate = staffDate; }

    public String getStaffStatus() { return staffStatus; }
    public void setStaffStatus(String staffStatus) { this.staffStatus = staffStatus; }

    public String getSupID() { return supID; }
    public void setSupID(String supID) { this.supID = supID; }
    
    public String getSupName() { return supName; }
    public void setSupName(String supName) { this.supName = supName; }
}