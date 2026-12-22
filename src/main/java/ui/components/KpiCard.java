package ui.components;

import ui.theme.AppColors;
import ui.theme.AppFonts;
import ui.theme.AppIcons;
import ui.theme.AppTheme;

import javax.swing.*;
import java.awt.*;

/**
 * The KPI hien dai tren Dashboard (icon nen nhat, tieu de, gia tri lon, chu thich).
 */
public class KpiCard extends JPanel {
    private final JLabel titleLbl;
    private final JLabel valueLabel = new JLabel("—");
    private final JLabel subLabel = new JLabel(" ");
    private final Color accent;

    public KpiCard(String title, String value, String subtitle, AppIcons.Name iconName, Color accent) {
        this.accent = accent;
        this.titleLbl = new JLabel(title);
        setLayout(new BorderLayout(12, 8));
        applyThemeColors();

        JPanel top = new JPanel(new BorderLayout());
        top.setOpaque(false);
        titleLbl.setFont(AppFonts.SMALL_BOLD);
        titleLbl.setForeground(AppColors.textSecondary());
        top.add(titleLbl, BorderLayout.CENTER);

        JPanel iconWrap = new JPanel(new GridBagLayout()) {
            @Override protected void paintComponent(Graphics g) {
                Graphics2D g2 = (Graphics2D) g.create();
                g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
                g2.setColor(new Color(accent.getRed(), accent.getGreen(), accent.getBlue(), 28));
                g2.fillRoundRect(0, 0, getWidth(), getHeight(), 10, 10);
                g2.dispose();
            }
        };
        iconWrap.setOpaque(false);
        iconWrap.setPreferredSize(new Dimension(36, 36));
        iconWrap.add(new JLabel(AppIcons.of(iconName, 18, accent)));
        top.add(iconWrap, BorderLayout.EAST);

        valueLabel.setText(value);
        valueLabel.setFont(AppFonts.KPI_VALUE);
        valueLabel.setForeground(AppColors.textPrimary());

        subLabel.setText(subtitle);
        subLabel.setFont(AppFonts.SMALL);
        subLabel.setForeground(AppColors.textMuted());

        JPanel body = new JPanel(new BorderLayout(0, 4));
        body.setOpaque(false);
        body.add(valueLabel, BorderLayout.CENTER);
        body.add(subLabel, BorderLayout.SOUTH);

        add(top, BorderLayout.NORTH);
        add(body, BorderLayout.CENTER);
    }

    public void setValue(String value, String subtitle) {
        valueLabel.setText(value);
        subLabel.setText(subtitle);
    }

    private void applyThemeColors() {
        setBackground(AppColors.cardBg());
        setBorder(BorderFactory.createCompoundBorder(
                new AppTheme.RoundedBorder(AppColors.border(), 12),
                BorderFactory.createEmptyBorder(16, 18, 16, 18)));
        if (titleLbl != null) titleLbl.setForeground(AppColors.textSecondary());
        if (valueLabel != null) valueLabel.setForeground(AppColors.textPrimary());
        if (subLabel != null) subLabel.setForeground(AppColors.textMuted());
    }

    @Override
    public void updateUI() {
        super.updateUI();
        if (accent != null) applyThemeColors();
    }

    @Override
    protected void paintComponent(Graphics g) {
        super.paintComponent(g);
        Graphics2D g2 = (Graphics2D) g.create();
        g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
        g2.setColor(accent);
        g2.fillRoundRect(0, 14, 4, Math.max(0, getHeight() - 28), 4, 4);
        g2.dispose();
    }
}
