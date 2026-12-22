package ui.components;

import ui.theme.AppFonts;

import javax.swing.*;
import javax.swing.table.DefaultTableCellRenderer;
import java.awt.*;
import java.math.BigDecimal;

/**
 * Renderer can phai so tien VND trong JTable.
 */
public class CurrencyCellRenderer extends DefaultTableCellRenderer {
    public CurrencyCellRenderer() {
        setHorizontalAlignment(SwingConstants.RIGHT);
        setBorder(BorderFactory.createEmptyBorder(0, 8, 0, 12));
    }

    @Override
    public Component getTableCellRendererComponent(JTable table, Object value, boolean isSelected,
                                                   boolean hasFocus, int row, int column) {
        Component c = super.getTableCellRendererComponent(table, value, isSelected, hasFocus, row, column);
        c.setFont(AppFonts.BODY);
        if (value instanceof BigDecimal bd) {
            setText(FormatUtil.vnd(bd));
        } else if (value instanceof Number n) {
            setText(FormatUtil.vnd(BigDecimal.valueOf(n.doubleValue())));
        }
        return c;
    }
}
