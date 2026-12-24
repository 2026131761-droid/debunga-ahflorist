package dao;

// Ralat yang boleh dipaparkan kepada customer (stok tak cukup, harga berubah, dan lain-lain)
public class OrderException extends Exception {

    private static final long serialVersionUID = 1L;

    private final boolean resetPayment;

    public OrderException(String message) {
        this(message, false);
    }

    public OrderException(String message, boolean resetPayment) {
        super(message);
        this.resetPayment = resetPayment;
    }

    // true = bayaran perlu dibuat semula (contoh harga berubah)
    public boolean isResetPayment() {
        return resetPayment;
    }
}