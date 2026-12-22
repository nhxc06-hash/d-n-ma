package ui.theme;

import java.awt.Font;

/**
 * He thong typography dong nhat voi Segoe UI (ho tro tieng Viet sac net tren Windows).
 */
public final class AppFonts {
    private AppFonts() {}

    public static final String FAMILY = "Segoe UI";

    public static final Font BRAND = new Font(FAMILY, Font.BOLD, 16);
    public static final Font PAGE_TITLE = new Font(FAMILY, Font.BOLD, 22);
    public static final Font SECTION_TITLE = new Font(FAMILY, Font.BOLD, 15);
    public static final Font CARD_TITLE = new Font(FAMILY, Font.BOLD, 13);
    public static final Font KPI_VALUE = new Font(FAMILY, Font.BOLD, 24);
    public static final Font BODY = new Font(FAMILY, Font.PLAIN, 13);
    public static final Font BODY_BOLD = new Font(FAMILY, Font.BOLD, 13);
    public static final Font SMALL = new Font(FAMILY, Font.PLAIN, 12);
    public static final Font SMALL_BOLD = new Font(FAMILY, Font.BOLD, 12);
    public static final Font BADGE = new Font(FAMILY, Font.BOLD, 11);
    public static final Font NAV = new Font(FAMILY, Font.PLAIN, 13);
    public static final Font NAV_ACTIVE = new Font(FAMILY, Font.BOLD, 13);
    public static final Font NAV_GROUP = new Font(FAMILY, Font.BOLD, 10);
    public static final Font MONO = new Font("Consolas", Font.PLAIN, 12);
}
