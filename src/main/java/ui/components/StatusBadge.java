package ui.components;

import ui.theme.AppColors;
import ui.theme.AppFonts;

import javax.swing.*;
import java.awt.*;

/**
 * Nhan trang thai dang pill (badge) voi mau ngu nghia dong nhat.
 */
public class StatusBadge extends JLabel {
    private Tone currentTone;
    private Color bgColor;
    private Color fgColor;

    public enum Tone { SUCCESS, WARNING, DANGER, INFO, NEUTRAL }

    public StatusBadge(String text, Tone tone) {
        super(text, SwingConstants.CENTER);
        setFont(AppFonts.BADGE);
        setOpaque(false);
        setBorder(BorderFactory.createEmptyBorder(3, 10, 3, 10));
        setTone(tone);
    }

    public void setTone(Tone tone) {
        this.currentTone = tone;
        switch (tone) {
            case SUCCESS -> { bgColor = AppColors.successBg(); fgColor = AppColors.SUCCESS; }
            case WARNING -> { bgColor = AppColors.warningBg(); fgColor = AppColors.WARNING; }
            case DANGER  -> { bgColor = AppColors.dangerBg();  fgColor = AppColors.DANGER; }
            case INFO    -> { bgColor = AppColors.infoBg();    fgColor = AppColors.INFO; }
            default      -> { bgColor = AppColors.neutralBg(); fgColor = AppColors.NEUTRAL; }
        }
        setForeground(fgColor);
        repaint();
    }

    @Override
    public void updateUI() {
        super.updateUI();
        if (currentTone != null) setTone(currentTone);
    }

    public static Tone toneFor(String raw) {
        if (raw == null) return Tone.NEUTRAL;
        return switch (raw.toUpperCase()) {
            case "AVAILABLE", "PAID", "RESOLVED", "ACTIVE", "HOẠT ĐỘNG", "TRỐNG", "ĐÃ THU ĐỦ", "HOÀN TẤT", "HIỆU LỰC" -> Tone.SUCCESS;
            case "OCCUPIED", "IN_PROGRESS", "PARTIALLY_PAID", "ĐANG THUÊ", "ĐANG XỬ LÝ", "THU 1 PHẦN" -> Tone.INFO;
            case "PENDING", "CHỜ TIẾP NHẬN", "CHỜ ĐĂNG KÝ" -> Tone.WARNING;
            case "MAINTENANCE", "UNPAID", "OVERDUE", "BẢO TRÌ", "CHƯA THU", "QUÁ HẠN", "KHÓA" -> Tone.DANGER;
            default -> Tone.NEUTRAL;
        };
    }

    @Override
    protected void paintComponent(Graphics g) {
        Graphics2D g2 = (Graphics2D) g.create();
        g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
        g2.setColor(bgColor);
        g2.fillRoundRect(0, 0, getWidth(), getHeight(), getHeight(), getHeight());
        g2.dispose();
        super.paintComponent(g);
    }
}
