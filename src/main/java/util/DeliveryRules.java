package util;

import java.io.Serializable;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class DeliveryRules {

    public static final ZoneId ZONE = ZoneId.of("Asia/Kuala_Lumpur");
    public static final LocalTime OPEN = LocalTime.of(10, 0);           // kedai buka
    public static final LocalTime CLOSE = LocalTime.of(22, 0);          // delivery terakhir
    public static final LocalTime SAME_DAY_START = LocalTime.of(12, 0); // 2 jam lepas buka
    public static final LocalTime CUTOFF = LocalTime.of(19, 0);         // had order hari sama

    public static class Delivery implements Serializable {
        private static final long serialVersionUID = 1L;
        public String method, address, message, time, area;
        public LocalDate date;
        public double fee;
    }

    public static int postcode(String address) {
        Matcher m = Pattern.compile("\\b\\d{5}\\b").matcher(address == null ? "" : address);
        int pc = -1;
        while (m.find()) pc = Integer.parseInt(m.group());
        return pc;
    }

    private static boolean isMelaka(int pc) { return pc >= 75000 && pc <= 78999; }

    private static boolean isOuterMelaka(int pc) { return pc >= 77000 || pc == 76100; }

    private static boolean isEast(int pc) {
        return (pc >= 87000 && pc <= 91999) || (pc >= 93000 && pc <= 98999);
    }

    // Sebelum 7pm: hari sama, 2 jam lepas order (paling awal 12pm). Kalau tak, esok 10am.
    public static LocalDateTime earliestDelivery(LocalDateTime now) {
        if (now.toLocalTime().isBefore(CUTOFF)) {
            LocalDateTime t = now.plusHours(2).truncatedTo(ChronoUnit.MINUTES);
            t = t.plusMinutes((30 - t.getMinute() % 30) % 30);   // bundarkan ke 30 minit
            return t.toLocalTime().isBefore(SAME_DAY_START) ? t.toLocalDate().atTime(SAME_DAY_START) : t;
        }
        return now.toLocalDate().plusDays(1).atTime(OPEN);
    }

    // Return null kalau OK, kalau tak return mesej error
    public static String check(Delivery d) {
        LocalDateTime now = LocalDateTime.now(ZONE);
        LocalDate today = now.toLocalDate();

        if (d.address.isEmpty() || d.address.length() > 255) return "Please enter your address (maximum 255 characters).";
        if (d.message != null && d.message.length() > 255) return "The message to the seller is too long.";
        int pc = postcode(d.address);
        if (pc < 0) return "Please include the 5-digit postcode in your address.";
        if (d.date == null) return "Please choose a date.";

        if ("delivery".equals(d.method)) {
            if (!isMelaka(pc)) return "Delivery is only available in Melaka. Please choose Post.";
            if (d.time == null || !d.time.matches("([01]\\d|2[0-3]):[0-5]\\d")) return "Please choose a delivery time.";
            LocalTime time = LocalTime.parse(d.time);
            if (time.isBefore(OPEN) || time.isAfter(CLOSE)) return "Delivery time must be between 10:00 AM and 10:00 PM.";
            if (d.date.atTime(time).isBefore(earliestDelivery(now))) {
                return "That delivery slot is no longer available. Please choose a later date or time.";
            }
            if (d.date.isAfter(today.plusDays(14))) return "Please choose a date within 14 days.";
            d.area = isOuterMelaka(pc) ? "Jasin/Alor Gajah" : "Melaka Tengah";
            d.fee = isOuterMelaka(pc) ? 25 : 15;

        } else if ("post".equals(d.method)) {
            LocalDate min = today.plusDays(isEast(pc) ? 8 : 5);
            if (d.date.isBefore(min) || d.date.isAfter(min.plusDays(14))) {
                return "Please choose a post date from " + min + " to " + min.plusDays(14) + ".";
            }
            d.time = "00:00";   // post tiada masa
            d.area = null;
            d.fee = 30;
        } else {
            return "Please choose Delivery or Post.";
        }
        return null;
    }
}