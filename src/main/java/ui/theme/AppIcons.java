package ui.theme;

import javax.swing.Icon;
import java.awt.*;
import java.awt.geom.*;

/**
 * Bo icon vector Java2D dong nhat (sac net tren moi muc DPI, tu dong doi mau theo theme).
 * Khong phu thuoc file anh ngoai nen dam bao khong bao gio bi loi thieu tai nguyen.
 */
public final class AppIcons {
    private AppIcons() {}

    public enum Name {
        LOGO, DASHBOARD, BUILDING, ROOM, TAG, USERS, CONTRACT, BOLT,
        INVOICE, MONEY, WRENCH, CHART, SHIELD, KEY, LOGOUT, SUN, MOON,
        SEARCH, PLUS, REFRESH, CHECK, CLOSE, ALERT, FILE, HOME, CALENDAR, USER
    }

    public static Icon of(Name name, int size, Color color) {
        return new VectorIcon(name, size, color);
    }

    public static Icon of(Name name, Color color) {
        return new VectorIcon(name, 16, color);
    }

    private static final class VectorIcon implements Icon {
        private final Name name;
        private final int size;
        private final Color color;

        VectorIcon(Name name, int size, Color color) {
            this.name = name;
            this.size = size;
            this.color = color;
        }

        @Override public int getIconWidth() { return size; }
        @Override public int getIconHeight() { return size; }

        @Override
        public void paintIcon(Component c, Graphics g, int x, int y) {
            Graphics2D g2 = (Graphics2D) g.create();
            g2.translate(x, y);
            double s = size / 24.0;
            g2.scale(s, s);
            g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
            g2.setRenderingHint(RenderingHints.KEY_STROKE_CONTROL, RenderingHints.VALUE_STROKE_PURE);
            g2.setColor(color);
            float sw = Math.max(1.8f, 1.9f);
            g2.setStroke(new BasicStroke(sw, BasicStroke.CAP_ROUND, BasicStroke.JOIN_ROUND));

            switch (name) {
                case LOGO -> {
                    g2.fillRoundRect(2, 2, 20, 20, 6, 6);
                    g2.setColor(Color.WHITE);
                    Path2D roof = new Path2D.Double();
                    roof.moveTo(6, 12); roof.lineTo(12, 6.5); roof.lineTo(18, 12);
                    g2.draw(roof);
                    g2.drawRect(8, 12, 8, 6);
                    g2.drawLine(12, 14, 12, 18);
                }
                case DASHBOARD -> {
                    g2.drawRoundRect(3, 3, 8, 8, 2, 2);
                    g2.drawRoundRect(13, 3, 8, 5, 2, 2);
                    g2.drawRoundRect(13, 10, 8, 11, 2, 2);
                    g2.drawRoundRect(3, 13, 8, 8, 2, 2);
                }
                case BUILDING -> {
                    g2.drawRoundRect(4, 3, 16, 18, 2, 2);
                    g2.drawLine(9, 7, 10, 7); g2.drawLine(14, 7, 15, 7);
                    g2.drawLine(9, 11, 10, 11); g2.drawLine(14, 11, 15, 11);
                    g2.drawLine(9, 15, 10, 15); g2.drawLine(14, 15, 15, 15);
                    g2.drawLine(10, 21, 10, 18); g2.drawLine(14, 21, 14, 18);
                }
                case ROOM -> {
                    g2.drawRoundRect(3, 4, 18, 16, 2, 2);
                    g2.drawLine(3, 12, 21, 12);
                    g2.drawLine(12, 4, 12, 12);
                    g2.drawLine(9, 16, 15, 16);
                }
                case HOME -> {
                    Path2D p = new Path2D.Double();
                    p.moveTo(3, 11); p.lineTo(12, 3); p.lineTo(21, 11);
                    g2.draw(p);
                    g2.drawRect(5, 10, 14, 11);
                    g2.drawRect(10, 15, 4, 6);
                }
                case TAG -> {
                    Path2D p = new Path2D.Double();
                    p.moveTo(3, 12); p.lineTo(12, 3); p.lineTo(20, 3);
                    p.lineTo(20, 11); p.lineTo(11, 20); p.closePath();
                    g2.draw(p);
                    g2.fillOval(14, 7, 3, 3);
                }
                case USERS -> {
                    g2.drawOval(5, 4, 6, 6);
                    g2.drawArc(2, 13, 12, 8, 0, 180);
                    g2.drawOval(14, 6, 5, 5);
                    g2.drawArc(13, 14, 9, 6, 0, 140);
                }
                case USER -> {
                    g2.drawOval(8, 4, 8, 8);
                    g2.drawArc(4, 14, 16, 8, 0, 180);
                }
                case CONTRACT, FILE -> {
                    g2.drawRoundRect(5, 3, 14, 18, 2, 2);
                    g2.drawLine(8, 8, 16, 8);
                    g2.drawLine(8, 12, 16, 12);
                    g2.drawLine(8, 16, 13, 16);
                }
                case BOLT -> {
                    Path2D p = new Path2D.Double();
                    p.moveTo(13, 2); p.lineTo(5, 13); p.lineTo(12, 13);
                    p.lineTo(11, 22); p.lineTo(19, 11); p.lineTo(12, 11); p.closePath();
                    g2.draw(p);
                }
                case INVOICE -> {
                    Path2D p = new Path2D.Double();
                    p.moveTo(5, 3); p.lineTo(19, 3); p.lineTo(19, 21);
                    p.lineTo(16, 19); p.lineTo(12, 21); p.lineTo(8, 19); p.lineTo(5, 21); p.closePath();
                    g2.draw(p);
                    g2.drawLine(8, 8, 16, 8);
                    g2.drawLine(8, 12, 16, 12);
                    g2.drawLine(8, 16, 13, 16);
                }
                case MONEY -> {
                    g2.drawRoundRect(3, 6, 18, 12, 3, 3);
                    g2.drawOval(9, 9, 6, 6);
                    g2.fillOval(5, 11, 2, 2);
                    g2.fillOval(17, 11, 2, 2);
                }
                case WRENCH -> {
                    g2.drawArc(12, 3, 9, 9, 45, 230);
                    g2.drawLine(14, 10, 5, 19);
                    g2.drawOval(3, 17, 4, 4);
                }
                case CHART -> {
                    g2.drawLine(4, 20, 20, 20);
                    g2.drawRect(6, 12, 3, 8);
                    g2.drawRect(11, 7, 3, 13);
                    g2.drawRect(16, 4, 3, 16);
                }
                case SHIELD -> {
                    Path2D p = new Path2D.Double();
                    p.moveTo(12, 3); p.lineTo(20, 6); p.lineTo(19, 13);
                    p.quadTo(17, 18, 12, 21); p.quadTo(7, 18, 5, 13);
                    p.lineTo(4, 6); p.closePath();
                    g2.draw(p);
                    g2.drawLine(9, 12, 11, 14); g2.drawLine(11, 14, 15, 9);
                }
                case KEY -> {
                    g2.drawOval(4, 8, 8, 8);
                    g2.drawLine(12, 12, 21, 12);
                    g2.drawLine(17, 12, 17, 16);
                    g2.drawLine(20, 12, 20, 15);
                }
                case LOGOUT -> {
                    g2.drawLine(9, 4, 5, 4); g2.drawLine(5, 4, 5, 20); g2.drawLine(5, 20, 9, 20);
                    g2.drawLine(10, 12, 20, 12);
                    g2.drawLine(16, 8, 20, 12); g2.drawLine(16, 16, 20, 12);
                }
                case SUN -> {
                    g2.drawOval(8, 8, 8, 8);
                    for (int i = 0; i < 8; i++) {
                        double a = i * Math.PI / 4;
                        g2.drawLine((int) (12 + Math.cos(a) * 6.5), (int) (12 + Math.sin(a) * 6.5),
                                (int) (12 + Math.cos(a) * 9.5), (int) (12 + Math.sin(a) * 9.5));
                    }
                }
                case MOON -> {
                    Path2D p = new Path2D.Double();
                    p.moveTo(19, 14.5);
                    p.curveTo(14, 15, 9.5, 10.5, 10, 5.5);
                    p.curveTo(6.2, 6.5, 4, 10.2, 4.5, 14);
                    p.curveTo(5.2, 18.2, 9.2, 20.5, 13.5, 19.5);
                    p.curveTo(16.2, 18.8, 18.1, 16.9, 19, 14.5);
                    g2.draw(p);
                }
                case SEARCH -> {
                    g2.drawOval(4, 4, 12, 12);
                    g2.drawLine(15, 15, 20, 20);
                }
                case PLUS -> {
                    g2.drawLine(12, 5, 12, 19);
                    g2.drawLine(5, 12, 19, 12);
                }
                case REFRESH -> {
                    g2.drawArc(4, 4, 16, 16, 30, 280);
                    g2.drawLine(18, 4, 20, 9);
                    g2.drawLine(15, 9, 20, 9);
                }
                case CHECK -> {
                    g2.drawLine(5, 12, 10, 17);
                    g2.drawLine(10, 17, 19, 7);
                }
                case CLOSE -> {
                    g2.drawLine(6, 6, 18, 18);
                    g2.drawLine(18, 6, 6, 18);
                }
                case ALERT -> {
                    Path2D p = new Path2D.Double();
                    p.moveTo(12, 3); p.lineTo(21, 20); p.lineTo(3, 20); p.closePath();
                    g2.draw(p);
                    g2.drawLine(12, 9, 12, 14);
                    g2.fillOval(11, 16, 2, 2);
                }
                case CALENDAR -> {
                    g2.drawRoundRect(3, 5, 18, 16, 2, 2);
                    g2.drawLine(3, 10, 21, 10);
                    g2.drawLine(8, 3, 8, 7); g2.drawLine(16, 3, 16, 7);
                }
            }
            g2.dispose();
        }
    }
}
