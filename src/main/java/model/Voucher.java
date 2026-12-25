package model;

import java.math.BigDecimal;
import java.sql.Date;

public class Voucher {

    private int voucherId;
    private String code;
    private String discountType;   // "FIXED" atau "PERCENT"
    private BigDecimal discountValue;
    private BigDecimal minSpend;
    private Date expiryDate;
    private boolean active;

    public Voucher() {
    }

    public Voucher(int voucherId, String code, String discountType,
                   BigDecimal discountValue, BigDecimal minSpend,
                   Date expiryDate, boolean active) {
        this.voucherId = voucherId;
        this.code = code;
        this.discountType = discountType;
        this.discountValue = discountValue;
        this.minSpend = minSpend;
        this.expiryDate = expiryDate;
        this.active = active;
    }

    public int getVoucherId() {
        return voucherId;
    }

    public void setVoucherId(int voucherId) {
        this.voucherId = voucherId;
    }

    public String getCode() {
        return code;
    }

    public void setCode(String code) {
        this.code = code;
    }

    public String getDiscountType() {
        return discountType;
    }

    public void setDiscountType(String discountType) {
        this.discountType = discountType;
    }

    public BigDecimal getDiscountValue() {
        return discountValue;
    }

    public void setDiscountValue(BigDecimal discountValue) {
        this.discountValue = discountValue;
    }

    public BigDecimal getMinSpend() {
        return minSpend;
    }

    public void setMinSpend(BigDecimal minSpend) {
        this.minSpend = minSpend;
    }

    public Date getExpiryDate() {
        return expiryDate;
    }

    public void setExpiryDate(Date expiryDate) {
        this.expiryDate = expiryDate;
    }

    public boolean isActive() {
        return active;
    }

    public void setActive(boolean active) {
        this.active = active;
    }
}