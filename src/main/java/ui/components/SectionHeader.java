package ui.components;

import ui.theme.AppColors;
import ui.theme.AppFonts;

import javax.swing.*;
import java.awt.*;

/**
 * Tieu de moi man hinh gom Ten + Mo ta + Thanh nut hanh dong ben phai.
 */
public class SectionHeader extends JPanel {
    private final JLabel titleLbl;
    private final JLabel subLbl;
    private final JPanel actionsPanel = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 0));

    public SectionHeader(String title, String subtitle) {
        setLayout(new BorderLayout(16, 0));
        setOpaque(false);
        setBorder(BorderFactory.createEmptyBorder(0, 0, 14, 0));

        JPanel left = new JPanel(new GridLayout(2, 1, 0, 2));
        left.setOpaque(false);
        titleLbl = new JLabel(title);
        titleLbl.setFont(AppFonts.PAGE_TITLE);
        titleLbl.setForeground(AppColors.textPrimary());
        subLbl = new JLabel(subtitle);
        subLbl.setFont(AppFonts.SMALL);
        subLbl.setForeground(AppColors.textSecondary());
        left.add(titleLbl);
        left.add(subLbl);

        actionsPanel.setOpaque(false);
        add(left, BorderLayout.WEST);
        add(actionsPanel, BorderLayout.EAST);
    }

    @Override
    public void updateUI() {
        super.updateUI();
        if (titleLbl != null) titleLbl.setForeground(AppColors.textPrimary());
        if (subLbl != null) subLbl.setForeground(AppColors.textSecondary());
    }

    public SectionHeader addAction(JComponent comp) {
        actionsPanel.add(comp);
        return this;
    }
}
