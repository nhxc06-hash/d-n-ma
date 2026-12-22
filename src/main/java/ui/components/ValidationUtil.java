package ui.components;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;

/**
 * Tap hop ham kiem tra du lieu dau vao (Validation) phia giao dien Java Swing.
 * Chan som cac loi nhap lieu truoc khi gui xuong tang Service (vi du: T03, BR02, BR04, BR05, BR09).
 */
public final class ValidationUtil {
    private ValidationUtil() {}

    private static final DateTimeFormatter INPUT_DATE = DateTimeFormatter.ofPattern("dd/MM/yyyy");

    public static boolean isBlank(String s) {
        return s == null || s.trim().isEmpty();
    }

    public static boolean isValidCitizenId(String cccd) {
        return cccd != null && cccd.trim().matches("\\d{12}");
    }

    public static boolean isValidPhone(String phone) {
        return phone != null && phone.trim().matches("0\\d{8,10}");
    }

    public static BigDecimal parseMoney(String raw) throws IllegalArgumentException {
        if (isBlank(raw)) throw new IllegalArgumentException("Vui lòng nhập số tiền.");
        String cleaned = raw.trim().replace(".", "").replace(",", "").replace("đ", "").replace(" ", "");
        try {
            return new BigDecimal(cleaned);
        } catch (NumberFormatException ex) {
            throw new IllegalArgumentException("Số tiền không hợp lệ: " + raw);
        }
    }

    public static BigDecimal parseDecimal(String raw, String fieldLabel) throws IllegalArgumentException {
        if (isBlank(raw)) throw new IllegalArgumentException("Vui lòng nhập " + fieldLabel + ".");
        String cleaned = raw.trim().replace(",", ".");
        try {
            return new BigDecimal(cleaned);
        } catch (NumberFormatException ex) {
            throw new IllegalArgumentException(fieldLabel + " không hợp lệ: " + raw);
        }
    }

    public static LocalDate parseDate(String raw, String fieldLabel) throws IllegalArgumentException {
        if (isBlank(raw)) throw new IllegalArgumentException("Vui lòng nhập " + fieldLabel + " (dd/MM/yyyy).");
        try {
            return LocalDate.parse(raw.trim(), INPUT_DATE);
        } catch (DateTimeParseException e1) {
            try {
                return LocalDate.parse(raw.trim()); // Cho phep yyyy-MM-dd
            } catch (DateTimeParseException e2) {
                throw new IllegalArgumentException(fieldLabel + " phải theo định dạng dd/MM/yyyy.");
            }
        }
    }

    public static String validateMeterReading(BigDecimal oldVal, BigDecimal newVal, String label) {
        if (oldVal == null || newVal == null) return "Thiếu chỉ số " + label + ".";
        if (oldVal.signum() < 0 || newVal.signum() < 0) return "Chỉ số " + label + " không được âm.";
        if (newVal.compareTo(oldVal) < 0) {
            return "Chỉ số " + label + " mới (" + FormatUtil.number(newVal)
                    + ") nhỏ hơn chỉ số cũ (" + FormatUtil.number(oldVal) + "). Vui lòng kiểm tra lại đồng hồ!";
        }
        return null;
    }

    public static String validatePaymentAmount(BigDecimal amount, BigDecimal remainingDebt) {
        if (amount == null || amount.signum() <= 0) return "Số tiền thu phải lớn hơn 0 đ.";
        if (remainingDebt == null || remainingDebt.signum() <= 0) return "Hóa đơn không còn dư nợ.";
        if (amount.compareTo(remainingDebt) > 0) {
            return "Số tiền thu (" + FormatUtil.vnd(amount) + ") vượt quá dư nợ còn lại ("
                    + FormatUtil.vnd(remainingDebt) + ").";
        }
        return null;
    }

    public static String validateContractDates(LocalDate start, LocalDate end, LocalDate today) {
        if (start == null || end == null) return "Vui lòng nhập đủ ngày bắt đầu và ngày kết thúc.";
        if (start.isAfter(today)) return "Ngày bắt đầu hợp đồng không được sau ngày hiện tại (BR03).";
        if (!end.isAfter(start)) return "Ngày kết thúc phải sau ngày bắt đầu (BR04).";
        return null;
    }
}
