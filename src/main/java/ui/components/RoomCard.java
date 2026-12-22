package ui.components;

import ui.contract.Models.RoomDTO;
import ui.contract.Models.RoomStatus;
import ui.theme.AppColors;
import ui.theme.AppFonts;
import ui.theme.AppTheme;

import javax.swing.*;
import java.awt.*;
import java.awt.event.MouseAdapter;
import java.awt.event.MouseEvent;
import java.math.BigDecimal;
import java.util.function.Consumer;

/**
 * The phong truc quan tren So do phong (UC04). Ho tro hover & click mo chi tiet.
 */
public class RoomCard extends JPanel {
    private boolean hovered = false;

    public RoomCard(RoomDTO room, Consumer<RoomDTO> onClick) {
        setLayout(new BorderLayout(0, 6));
        setPreferredSize(new Dimension(210, 132));
        setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        setBackground(AppColors.cardBg());

        Color statusColor = switch (room.status()) {
            case AVAILABLE -> AppColors.SUCCESS;
            case OCCUPIED -> AppColors.INFO;
            case MAINTENANCE -> AppColors.DANGER;
        };
        StatusBadge.Tone tone = switch (room.status()) {
            case AVAILABLE -> StatusBadge.Tone.SUCCESS;
            case OCCUPIED -> StatusBadge.Tone.INFO;
            case MAINTENANCE -> StatusBadge.Tone.DANGER;
        };

        setBorder(BorderFactory.createCompoundBorder(
                new AppTheme.RoundedBorder(AppColors.border(), 12),
                BorderFactory.createEmptyBorder(12, 14, 12, 14)));

        JPanel top = new JPanel(new BorderLayout(6, 0));
        top.setOpaque(false);
        JLabel codeLbl = new JLabel(room.roomCode());
        codeLbl.setFont(new Font(AppFonts.FAMILY, Font.BOLD, 16));
        codeLbl.setForeground(AppColors.textPrimary());
        top.add(codeLbl, BorderLayout.WEST);
        top.add(new StatusBadge(FormatUtil.roomStatusLabel(room.status()), tone), BorderLayout.EAST);

        JPanel mid = new JPanel(new GridLayout(3, 1, 0, 2));
        mid.setOpaque(false);
        JLabel typeLbl = new JLabel(room.roomTypeName() + " • Tầng " + room.floorNo());
        typeLbl.setFont(AppFonts.SMALL);
        typeLbl.setForeground(AppColors.textSecondary());

        String tenantText = room.status() == RoomStatus.OCCUPIED && room.tenantName() != null
                ? room.tenantName()
                : (room.status() == RoomStatus.MAINTENANCE ? "Đang sửa chữa / bảo trì" : "Sẵn sàng cho thuê");
        JLabel tenantLbl = new JLabel(tenantText);
        tenantLbl.setFont(AppFonts.SMALL_BOLD);
        tenantLbl.setForeground(room.status() == RoomStatus.OCCUPIED ? AppColors.textPrimary() : AppColors.textMuted());

        String moneyText;
        Color moneyColor = AppColors.textSecondary();
        if (room.totalDebt() != null && room.totalDebt().compareTo(BigDecimal.ZERO) > 0) {
            moneyText = "Nợ: " + FormatUtil.vnd(room.totalDebt());
            moneyColor = AppColors.DANGER;
        } else if (room.agreedRent() != null) {
            moneyText = FormatUtil.vnd(room.agreedRent()) + "/tháng";
        } else {
            moneyText = FormatUtil.vnd(room.currentRate()) + "/tháng";
        }
        JLabel moneyLbl = new JLabel(moneyText);
        moneyLbl.setFont(AppFonts.SMALL_BOLD);
        moneyLbl.setForeground(moneyColor);

        mid.add(typeLbl);
        mid.add(tenantLbl);
        mid.add(moneyLbl);

        add(top, BorderLayout.NORTH);
        add(mid, BorderLayout.CENTER);

        putClientProperty("statusColor", statusColor);
        addMouseListener(new MouseAdapter() {
            @Override public void mouseEntered(MouseEvent e) {
                hovered = true;
                setBorder(BorderFactory.createCompoundBorder(
                        new AppTheme.RoundedBorder(statusColor, 12),
                        BorderFactory.createEmptyBorder(12, 14, 12, 14)));
                repaint();
            }
            @Override public void mouseExited(MouseEvent e) {
                hovered = false;
                setBorder(BorderFactory.createCompoundBorder(
                        new AppTheme.RoundedBorder(AppColors.border(), 12),
                        BorderFactory.createEmptyBorder(12, 14, 12, 14)));
                repaint();
            }
            @Override public void mouseClicked(MouseEvent e) {
                if (onClick != null) onClick.accept(room);
            }
        });
    }

    @Override
    protected void paintComponent(Graphics g) {
        Graphics2D g2 = (Graphics2D) g.create();
        g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
        g2.setColor(hovered ? AppColors.cardAltBg() : AppColors.cardBg());
        g2.fillRoundRect(0, 0, getWidth(), getHeight(), 12, 12);
        Color sc = (Color) getClientProperty("statusColor");
        if (sc != null) {
            g2.setColor(sc);
            g2.fillRoundRect(0, 0, getWidth(), 4, 4, 4);
        }
        g2.dispose();
    }
}
