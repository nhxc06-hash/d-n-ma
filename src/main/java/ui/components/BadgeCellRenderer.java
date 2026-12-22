package ui.components;

import javax.swing.*;
import javax.swing.table.TableCellRenderer;
import java.awt.*;

/**
 * Renderer ve StatusBadge can giua ben trong o JTable.
 */
public class BadgeCellRenderer extends JPanel implements TableCellRenderer {
    private final StatusBadge badge = new StatusBadge("", StatusBadge.Tone.NEUTRAL);

    public BadgeCellRenderer() {
        setLayout(new GridBagLayout());
        setOpaque(true);
        add(badge);
    }

    @Override
    public Component getTableCellRendererComponent(JTable table, Object value, boolean isSelected,
                                                   boolean hasFocus, int row, int column) {
        String text = value == null ? "—" : value.toString();
        badge.setText(text);
        badge.setTone(StatusBadge.toneFor(text));
        if (isSelected) {
            setBackground(table.getSelectionBackground());
        } else {
            Color alt = UIManager.getColor("Table.alternateRowColor");
            setBackground(row % 2 == 1 && alt != null ? alt : table.getBackground());
        }
        return this;
    }
}
