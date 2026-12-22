package ui.theme;

import com.formdev.flatlaf.FlatDarkLaf;
import com.formdev.flatlaf.FlatLaf;
import com.formdev.flatlaf.FlatLightLaf;

import javax.swing.*;
import java.awt.*;

/**
 * Thiet lap FlatLaf (Light / Dark) va tuy bien style cho JTable, Button, Input, Dialog.
 */
public final class AppTheme {
    private AppTheme() {}

    public static void setup(boolean dark) {
        AppColors.setDark(dark);
        try {
            if (dark) {
                FlatDarkLaf.setup();
            } else {
                FlatLightLaf.setup();
            }
        } catch (Exception ignored) {
            // Fallback an toan neu moi truong dac biet
        }
        applyDefaults();
    }

    public static void toggleTheme(Window root) {
        boolean nextDark = !AppColors.isDark();
        setup(nextDark);
        FlatLaf.updateUI();
        if (root != null) {
            SwingUtilities.updateComponentTreeUI(root);
            root.revalidate();
            root.repaint();
        }
    }

    private static void applyDefaults() {
        UIManager.put("defaultFont", AppFonts.BODY);
        UIManager.put("Component.arc", 10);
        UIManager.put("Button.arc", 10);
        UIManager.put("TextComponent.arc", 10);
        UIManager.put("CheckBox.arc", 6);
        UIManager.put("ProgressBar.arc", 8);
        UIManager.put("Component.focusWidth", 1);
        UIManager.put("Component.accentColor", AppColors.PRIMARY);
        UIManager.put("Component.focusColor", AppColors.PRIMARY);
        UIManager.put("ScrollBar.width", 10);
        UIManager.put("ScrollBar.thumbArc", 999);
        UIManager.put("ScrollBar.trackArc", 999);
        UIManager.put("ScrollPane.showButtons", false);

        // Input & Buttons
        UIManager.put("TextField.margin", new Insets(5, 10, 5, 10));
        UIManager.put("PasswordField.margin", new Insets(5, 10, 5, 10));
        UIManager.put("Button.margin", new Insets(7, 14, 7, 14));
        UIManager.put("Button.default.background", AppColors.PRIMARY);
        UIManager.put("Button.default.foreground", Color.WHITE);
        UIManager.put("Button.default.hoverBackground", AppColors.PRIMARY_DARK);

        // Table
        UIManager.put("Table.rowHeight", 36);
        UIManager.put("Table.showHorizontalLines", true);
        UIManager.put("Table.showVerticalLines", false);
        UIManager.put("Table.gridColor", AppColors.border());
        UIManager.put("Table.intercellSpacing", new Dimension(0, 1));
        UIManager.put("Table.selectionBackground", AppColors.primarySoft());
        UIManager.put("Table.selectionForeground", AppColors.textPrimary());
        UIManager.put("Table.alternateRowColor", AppColors.tableStripe());
        UIManager.put("TableHeader.height", 38);
        UIManager.put("TableHeader.font", AppFonts.SMALL_BOLD);
        UIManager.put("TableHeader.background", AppColors.tableHeaderBg());
        UIManager.put("TableHeader.foreground", AppColors.textSecondary());
        UIManager.put("TableHeader.separatorColor", AppColors.border());

        // Tabs & Dialogs
        UIManager.put("TabbedPane.tabHeight", 38);
        UIManager.put("TabbedPane.selectedBackground", AppColors.cardBg());
        UIManager.put("TabbedPane.underlineColor", AppColors.PRIMARY);
        UIManager.put("TabbedPane.tabSeparatorsFullHeight", false);
        UIManager.put("OptionPane.messageFont", AppFonts.BODY);
        UIManager.put("OptionPane.buttonFont", AppFonts.BODY_BOLD);
        UIManager.put("TitlePane.unifiedBackground", true);
    }

    public static JButton primaryButton(String text, AppIcons.Name icon) {
        JButton btn = new JButton(text);
        if (icon != null) btn.setIcon(AppIcons.of(icon, 15, Color.WHITE));
        btn.setFont(AppFonts.BODY_BOLD);
        btn.setBackground(AppColors.PRIMARY);
        btn.setForeground(Color.WHITE);
        btn.setFocusPainted(false);
        btn.setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        btn.putClientProperty("FlatLaf.style", "hoverBackground: #1D4ED8; pressedBackground: #1E40AF; borderWidth: 0");
        return btn;
    }

    public static JButton secondaryButton(String text, AppIcons.Name icon) {
        JButton btn = new JButton(text);
        if (icon != null) btn.setIcon(AppIcons.of(icon, 15, AppColors.textSecondary()));
        btn.setFont(AppFonts.BODY);
        btn.setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        btn.setFocusPainted(false);
        return btn;
    }

    public static JButton dangerButton(String text, AppIcons.Name icon) {
        JButton btn = new JButton(text);
        if (icon != null) btn.setIcon(AppIcons.of(icon, 15, Color.WHITE));
        btn.setFont(AppFonts.BODY_BOLD);
        btn.setBackground(AppColors.DANGER);
        btn.setForeground(Color.WHITE);
        btn.setFocusPainted(false);
        btn.setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        btn.putClientProperty("FlatLaf.style", "hoverBackground: #B91C1C; borderWidth: 0");
        return btn;
    }

    public static JButton successButton(String text, AppIcons.Name icon) {
        JButton btn = new JButton(text);
        if (icon != null) btn.setIcon(AppIcons.of(icon, 15, Color.WHITE));
        btn.setFont(AppFonts.BODY_BOLD);
        btn.setBackground(AppColors.SUCCESS);
        btn.setForeground(Color.WHITE);
        btn.setFocusPainted(false);
        btn.setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        btn.putClientProperty("FlatLaf.style", "hoverBackground: #15803D; borderWidth: 0");
        return btn;
    }

    public static JPanel cardPanel(LayoutManager layout) {
        JPanel panel = new JPanel(layout) {
            @Override public void updateUI() {
                super.updateUI();
                setBackground(AppColors.cardBg());
                setBorder(BorderFactory.createCompoundBorder(
                        new RoundedBorder(AppColors.border(), 12),
                        BorderFactory.createEmptyBorder(16, 16, 16, 16)));
            }
        };
        panel.setBackground(AppColors.cardBg());
        panel.setBorder(BorderFactory.createCompoundBorder(
                new RoundedBorder(AppColors.border(), 12),
                BorderFactory.createEmptyBorder(16, 16, 16, 16)));
        return panel;
    }

    public static void styleTable(JTable table) {
        table.setFont(AppFonts.BODY);
        table.setRowHeight(36);
        table.setFillsViewportHeight(true);
        table.setSelectionMode(ListSelectionModel.SINGLE_SELECTION);
        table.getTableHeader().setReorderingAllowed(false);
        table.setAutoCreateRowSorter(true);
        table.putClientProperty("terminateEditOnFocusLost", Boolean.TRUE);
    }

    public static void styleField(JTextField field, String placeholder) {
        field.setFont(AppFonts.BODY);
        if (placeholder != null) {
            field.putClientProperty("JTextField.placeholderText", placeholder);
        }
    }

    /** Rounded border don gian phuc vu Card / Badge. */
    public static class RoundedBorder extends javax.swing.border.AbstractBorder {
        private final Color color;
        private final int radius;

        public RoundedBorder(Color color, int radius) {
            this.color = color;
            this.radius = radius;
        }

        @Override
        public void paintBorder(Component c, Graphics g, int x, int y, int w, int h) {
            Graphics2D g2 = (Graphics2D) g.create();
            g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
            g2.setColor(color);
            g2.drawRoundRect(x, y, w - 1, h - 1, radius, radius);
            g2.dispose();
        }

        @Override public Insets getBorderInsets(Component c) { return new Insets(1, 1, 1, 1); }
    }
}
