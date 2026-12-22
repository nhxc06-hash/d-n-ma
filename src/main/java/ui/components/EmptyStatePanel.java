package ui.components;

import ui.theme.AppColors;
import ui.theme.AppFonts;
import ui.theme.AppIcons;

import javax.swing.*;
import java.awt.*;

/**
 * Trang thai trong than thien khi bang/danh sach khong co du lieu.
 */
public class EmptyStatePanel extends JPanel {
    public EmptyStatePanel(String title, String hint) {
        setLayout(new GridBagLayout());
        setOpaque(false);
        JPanel box = new JPanel();
        box.setLayout(new BoxLayout(box, BoxLayout.Y_AXIS));
        box.setOpaque(false);

        JLabel icon = new JLabel(AppIcons.of(AppIcons.Name.ALERT, 36, AppColors.textMuted()));
        icon.setAlignmentX(Component.CENTER_ALIGNMENT);
        JLabel t = new JLabel(title);
        t.setFont(AppFonts.SECTION_TITLE);
        t.setForeground(AppColors.textSecondary());
        t.setAlignmentX(Component.CENTER_ALIGNMENT);
        JLabel h = new JLabel(hint);
        h.setFont(AppFonts.SMALL);
        h.setForeground(AppColors.textMuted());
        h.setAlignmentX(Component.CENTER_ALIGNMENT);

        box.add(icon);
        box.add(Box.createVerticalStrut(8));
        box.add(t);
        box.add(Box.createVerticalStrut(4));
        box.add(h);
        add(box);
    }
}
