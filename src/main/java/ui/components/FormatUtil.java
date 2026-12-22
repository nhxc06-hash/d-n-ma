package ui.components;

import ui.contract.Models.*;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.text.DecimalFormat;
import java.text.DecimalFormatSymbols;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.util.Locale;

/**
 * Dinh dang tien VND, ngay thang, chi so va nhan tieng Viet dong nhat.
 */
public final class FormatUtil {
    private FormatUtil() {}

    private static final DecimalFormatSymbols VN_SYMBOLS = new DecimalFormatSymbols(Locale.forLanguageTag("vi-VN"));
    static {
        VN_SYMBOLS.setGroupingSeparator('.');
        VN_SYMBOLS.setDecimalSeparator(',');
    }

    private static final DecimalFormat VND_FORMAT = new DecimalFormat("#,##0", VN_SYMBOLS);
    private static final DecimalFormat METER_FORMAT = new DecimalFormat("#,##0.0", VN_SYMBOLS);
    private static final DateTimeFormatter DATE_FMT = DateTimeFormatter.ofPattern("dd/MM/yyyy");
    private static final DateTimeFormatter DATETIME_FMT = DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm");

    public static String vnd(BigDecimal amount) {
        if (amount == null) return "0 đ";
        return VND_FORMAT.format(amount.setScale(0, RoundingMode.HALF_UP)) + " đ";
    }

    public static String number(BigDecimal val) {
        if (val == null) return "0";
        return METER_FORMAT.format(val);
    }

    public static String date(LocalDate d) {
        return d == null ? "—" : d.format(DATE_FMT);
    }

    public static String dateTime(LocalDateTime dt) {
        return dt == null ? "—" : dt.format(DATETIME_FMT);
    }

    public static String period(int month, int year) {
        return String.format("%02d/%d", month, year);
    }

    /**
     * Cong thuc tinh tien phong thang le khop voi de cuong va sp_GenerateMonthlyInvoice:
     * Tien phong = gia thue thoa thuan * (so ngay o gom ca ngay vao va ngay tra) / so ngay trong thang, lam tron den dong.
     * Vi du: 3.500.000 * 16 / 30 = 1.866.667 d.
     */
    public static BigDecimal calculateProratedRent(BigDecimal monthlyRent, LocalDate from, LocalDate to) {
        if (monthlyRent == null || from == null || to == null || to.isBefore(from)) {
            return BigDecimal.ZERO;
        }
        int daysInMonth = YearMonth.from(from).lengthOfMonth();
        long stayedDays = ChronoUnit.DAYS.between(from, to) + 1;
        return monthlyRent.multiply(BigDecimal.valueOf(stayedDays))
                .divide(BigDecimal.valueOf(daysInMonth), 0, RoundingMode.HALF_UP);
    }

    public static String roomStatusLabel(RoomStatus s) {
        if (s == null) return "—";
        return switch (s) {
            case AVAILABLE -> "Trống";
            case OCCUPIED -> "Đang thuê";
            case MAINTENANCE -> "Bảo trì";
        };
    }

    public static String contractStatusLabel(ContractStatus s) {
        if (s == null) return "—";
        return switch (s) {
            case ACTIVE -> "Hiệu lực";
            case TERMINATED -> "Đã thanh lý";
        };
    }

    public static String invoiceStatusLabel(InvoiceStatus s) {
        if (s == null) return "—";
        return switch (s) {
            case UNPAID -> "Chưa thu";
            case PARTIALLY_PAID -> "Thu 1 phần";
            case PAID -> "Đã thu đủ";
            case CANCELLED -> "Đã hủy";
        };
    }

    public static String ticketStatusLabel(TicketStatus s) {
        if (s == null) return "—";
        return switch (s) {
            case PENDING -> "Chờ tiếp nhận";
            case IN_PROGRESS -> "Đang xử lý";
            case RESOLVED -> "Hoàn tất";
            case CANCELLED -> "Đã hủy";
        };
    }

    public static String paymentMethodLabel(PaymentMethod m) {
        if (m == null) return "—";
        return switch (m) {
            case CASH -> "Tiền mặt";
            case TRANSFER -> "Chuyển khoản";
        };
    }

    public static String lineTypeLabel(String type) {
        if (type == null) return "—";
        return switch (type.toUpperCase(Locale.ROOT)) {
            case "RENT" -> "Tiền phòng";
            case "ELECTRIC", "ELECTRICITY" -> "Tiền điện";
            case "WATER" -> "Tiền nước";
            case "SERVICE" -> "Dịch vụ";
            case "REPAIR" -> "Phụ thu sự cố";
            default -> type;
        };
    }

    public static String roleLabel(Role role) {
        if (role == null) return "—";
        return switch (role) {
            case ADMIN -> "Chủ chuỗi (ADMIN)";
            case MANAGER -> "Quản lý cơ sở (MANAGER)";
            case STAFF -> "Nhân viên (STAFF)";
            case TENANT -> "Khách thuê (TENANT)";
        };
    }

    public static String shortCode(String code, int maxLen) {
        if (code == null || code.length() <= maxLen) return code == null ? "—" : code;
        return code.substring(0, maxLen) + "…";
    }
}
