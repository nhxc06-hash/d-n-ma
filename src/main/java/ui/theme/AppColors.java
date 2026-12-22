package ui.theme;

import java.awt.Color;

/**
 * Bang mau Enterprise Management System ho tro ca Light va Dark theme.
 */
public final class AppColors {
    private AppColors() {}

    private static boolean dark = false;

    public static void setDark(boolean isDark) { dark = isDark; }
    public static boolean isDark() { return dark; }

    // Brand / Accent
    public static final Color PRIMARY = new Color(0x2563EB);
    public static final Color PRIMARY_DARK = new Color(0x1D4ED8);
    public static final Color PRIMARY_LIGHT = new Color(0xDBEAFE);
    public static final Color PRIMARY_SOFT_DARK = new Color(0x1E3A5F);

    // Sidebar (luon chuyen nghiep, dark slate)
    public static final Color SIDEBAR_BG = new Color(0x0F172A);
    public static final Color SIDEBAR_BG_ELEVATED = new Color(0x1E293B);
    public static final Color SIDEBAR_HOVER = new Color(0x1E293B);
    public static final Color SIDEBAR_ACTIVE = new Color(0x2563EB);
    public static final Color SIDEBAR_TEXT = new Color(0xCBD5E1);
    public static final Color SIDEBAR_TEXT_MUTED = new Color(0x64748B);
    public static final Color SIDEBAR_BORDER = new Color(0x1E293B);

    // Semantic Status
    public static final Color SUCCESS = new Color(0x16A34A);
    public static final Color SUCCESS_BG_LIGHT = new Color(0xDCFCE7);
    public static final Color SUCCESS_BG_DARK = new Color(0x143322);

    public static final Color WARNING = new Color(0xD97706);
    public static final Color WARNING_BG_LIGHT = new Color(0xFEF3C7);
    public static final Color WARNING_BG_DARK = new Color(0x3B2A12);

    public static final Color DANGER = new Color(0xDC2626);
    public static final Color DANGER_BG_LIGHT = new Color(0xFEE2E2);
    public static final Color DANGER_BG_DARK = new Color(0x3D1818);

    public static final Color INFO = new Color(0x0284C7);
    public static final Color INFO_BG_LIGHT = new Color(0xE0F2FE);
    public static final Color INFO_BG_DARK = new Color(0x113146);

    public static final Color NEUTRAL = new Color(0x64748B);
    public static final Color NEUTRAL_BG_LIGHT = new Color(0xF1F5F9);
    public static final Color NEUTRAL_BG_DARK = new Color(0x273244);

    public static final Color PURPLE = new Color(0x7C3AED);

    // Dynamic surfaces
    public static Color canvasBg() {
        return dark ? new Color(0x0F172A) : new Color(0xF1F5F9);
    }

    public static Color cardBg() {
        return dark ? new Color(0x1E293B) : Color.WHITE;
    }

    public static Color cardAltBg() {
        return dark ? new Color(0x243247) : new Color(0xF8FAFC);
    }

    public static Color border() {
        return dark ? new Color(0x334155) : new Color(0xE2E8F0);
    }

    public static Color textPrimary() {
        return dark ? new Color(0xF1F5F9) : new Color(0x0F172A);
    }

    public static Color textSecondary() {
        return dark ? new Color(0x94A3B8) : new Color(0x475569);
    }

    public static Color textMuted() {
        return dark ? new Color(0x64748B) : new Color(0x94A3B8);
    }

    public static Color primarySoft() {
        return dark ? PRIMARY_SOFT_DARK : PRIMARY_LIGHT;
    }

    public static Color successBg() { return dark ? SUCCESS_BG_DARK : SUCCESS_BG_LIGHT; }
    public static Color warningBg() { return dark ? WARNING_BG_DARK : WARNING_BG_LIGHT; }
    public static Color dangerBg() { return dark ? DANGER_BG_DARK : DANGER_BG_LIGHT; }
    public static Color infoBg() { return dark ? INFO_BG_DARK : INFO_BG_LIGHT; }
    public static Color neutralBg() { return dark ? NEUTRAL_BG_DARK : NEUTRAL_BG_LIGHT; }

    public static Color tableStripe() {
        return dark ? new Color(0x1A2538) : new Color(0xF8FAFC);
    }

    public static Color tableHeaderBg() {
        return dark ? new Color(0x253349) : new Color(0xF8FAFC);
    }

    public static Color headerBg() {
        return dark ? new Color(0x1E293B) : Color.WHITE;
    }
}
