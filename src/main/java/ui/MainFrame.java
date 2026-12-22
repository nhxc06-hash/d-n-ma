package ui;

import ui.admin.*;
import ui.components.DialogUtil;
import ui.contract.BackendGateway;
import ui.contract.Models.BranchDTO;
import ui.contract.ServiceException;
import ui.contract.SessionContext;
import ui.navigation.AppNavigator;
import ui.navigation.Route;
import ui.tenant.TenantContractPanel;
import ui.tenant.TenantInvoicePanel;
import ui.tenant.TenantTicketPanel;
import ui.theme.AppColors;
import ui.theme.AppFonts;
import ui.theme.AppIcons;
import ui.theme.AppTheme;

import javax.swing.*;
import java.awt.*;
import java.util.*;
import java.util.List;

/**
 * Cua so chinh cua ung dung (Enterprise Layout: Sidebar + Header + CardLayout + StatusBar).
 * Tu dong phan quyen menu va man hinh theo 04 tac nhan A01-A04.
 */
public class MainFrame extends JFrame {
    private final BackendGateway gateway;
    private final SessionContext session;
    private final Runnable onLogout;

    private final CardLayout cardLayout = new CardLayout();
    private final JPanel contentArea = new JPanel(cardLayout);
    private final AppNavigator navigator;
    private final Map<Route, JButton> navButtons = new EnumMap<>(Route.class);

    private final JLabel pageTitleLabel = new JLabel("Tổng quan");
    private final JComboBox<BranchItem> branchCombo = new JComboBox<>();
    private final JLabel statusMsgLabel = new JLabel("Sẵn sàng");
    private final JButton themeToggleBtn = new JButton();

    private Long selectedBranchId = null; // null = Tat ca co so (chi A01 hoac nhan vien nhieu co so)
    private final List<Runnable> branchChangeListeners = new ArrayList<>();

    public record BranchItem(Long id, String label) {
        @Override public String toString() { return label; }
    }

    public MainFrame(BackendGateway gateway, SessionContext session, Runnable onLogout) {
        this.gateway = gateway;
        this.session = session;
        this.onLogout = onLogout;
        this.navigator = new AppNavigator(session, cardLayout, contentArea);

        setTitle("RentChain ERP • Hệ thống Quản lý Chuỗi Nhà Trọ");
        setDefaultCloseOperation(JFrame.EXIT_ON_CLOSE);
        setSize(1360, 820);
        setMinimumSize(new Dimension(1120, 680));
        setLocationRelativeTo(null);

        initBranches();
        registerScreens();

        JPanel root = new JPanel(new BorderLayout()) {
            @Override public void updateUI() {
                super.updateUI();
                setBackground(AppColors.canvasBg());
            }
        };
        root.setBackground(AppColors.canvasBg());
        root.add(buildSidebar(), BorderLayout.WEST);

        JPanel right = new JPanel(new BorderLayout()) {
            @Override public void updateUI() {
                super.updateUI();
                setBackground(AppColors.canvasBg());
            }
        };
        right.setBackground(AppColors.canvasBg());
        right.add(buildHeader(), BorderLayout.NORTH);

        JPanel contentWrap = new JPanel(new BorderLayout()) {
            @Override public void updateUI() {
                super.updateUI();
                setBackground(AppColors.canvasBg());
            }
        };
        contentWrap.setBackground(AppColors.canvasBg());
        contentWrap.setBorder(BorderFactory.createEmptyBorder(18, 22, 18, 22));
        contentArea.setOpaque(false);
        contentWrap.add(contentArea, BorderLayout.CENTER);
        right.add(contentWrap, BorderLayout.CENTER);
        right.add(buildStatusBar(), BorderLayout.SOUTH);

        root.add(right, BorderLayout.CENTER);
        setContentPane(root);

        navigator.setOnRouteChanged(route -> {
            pageTitleLabel.setText(route.getLabel());
            statusMsgLabel.setText("Đang xem: " + route.getLabel());
            highlightNav(route);
        });

        try {
            navigator.navigate(Route.defaultRouteFor(session.getRole()));
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    public Long getSelectedBranchId() { return selectedBranchId; }

    public void addBranchChangeListener(Runnable listener) {
        branchChangeListeners.add(listener);
    }

    public void setStatusMessage(String msg) {
        statusMsgLabel.setText(msg);
    }

    private void initBranches() {
        if (!session.isEmployee()) return;
        try {
            List<BranchDTO> list = gateway.getBranches(session);
            if (session.isAdmin() || list.size() > 1) {
                branchCombo.addItem(new BranchItem(null, "Tất cả cơ sở (" + list.size() + ")"));
            }
            for (BranchDTO b : list) {
                branchCombo.addItem(new BranchItem(b.id(), b.code() + " - " + b.name()));
            }
            if (branchCombo.getItemCount() > 0) {
                selectedBranchId = branchCombo.getItemAt(0).id();
            }
            branchCombo.setEnabled(branchCombo.getItemCount() > 1);
            branchCombo.addActionListener(e -> {
                BranchItem item = (BranchItem) branchCombo.getSelectedItem();
                selectedBranchId = item != null ? item.id() : null;
                for (Runnable r : branchChangeListeners) r.run();
                navigator.refreshCurrent();
            });
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void registerScreens() {
        if (session.isTenant()) {
            TenantContractPanel tcp = new TenantContractPanel(gateway, session);
            TenantInvoicePanel tip = new TenantInvoicePanel(gateway, session);
            TenantTicketPanel ttp = new TenantTicketPanel(gateway, session);
            navigator.register(Route.TENANT_CONTRACT, tcp, tcp::refresh);
            navigator.register(Route.TENANT_INVOICES, tip, tip::refresh);
            navigator.register(Route.TENANT_TICKETS, ttp, ttp::refresh);
            return;
        }
        DashboardPanel dash = new DashboardPanel(gateway, session, this::getSelectedBranchId, this::navigateSafe);
        navigator.register(Route.DASHBOARD, dash, dash::refresh);

        if (session.isAdmin()) {
            BranchPanel bp = new BranchPanel(gateway, session);
            ServicePanel sp = new ServicePanel(gateway, session);
            StaffPanel stp = new StaffPanel(gateway, session);
            navigator.register(Route.BRANCHES, bp, bp::refresh);
            navigator.register(Route.SERVICES, sp, sp::refresh);
            navigator.register(Route.STAFF, stp, stp::refresh);
        }

        RoomMapPanel rmp = new RoomMapPanel(gateway, session, this::getSelectedBranchId, this::navigateSafe);
        navigator.register(Route.ROOMS, rmp, rmp::refresh);

        if (Route.RATES.isAllowedFor(session.getRole())) {
            RatePanel rp = new RatePanel(gateway, session, this::getSelectedBranchId);
            navigator.register(Route.RATES, rp, rp::refresh);
        }

        TenantPanel tp = new TenantPanel(gateway, session, this::getSelectedBranchId);
        navigator.register(Route.TENANTS, tp, tp::refresh);

        ContractPanel cp = new ContractPanel(gateway, session, this::getSelectedBranchId);
        navigator.register(Route.CONTRACTS, cp, cp::refresh);

        if (Route.METER_READINGS.isAllowedFor(session.getRole())) {
            MeterReadingPanel mrp = new MeterReadingPanel(gateway, session, this::getSelectedBranchId);
            navigator.register(Route.METER_READINGS, mrp, mrp::refresh);
        }

        InvoicePanel ip = new InvoicePanel(gateway, session, this::getSelectedBranchId);
        navigator.register(Route.INVOICES, ip, ip::refresh);

        MaintenanceAdminPanel mp = new MaintenanceAdminPanel(gateway, session, this::getSelectedBranchId);
        navigator.register(Route.MAINTENANCE, mp, mp::refresh);

        if (Route.REPORTS.isAllowedFor(session.getRole())) {
            ReportPanel rep = new ReportPanel(gateway, session, this::getSelectedBranchId);
            navigator.register(Route.REPORTS, rep, rep::refresh);
        }
    }

    public void navigateSafe(Route route) {
        try {
            navigator.navigate(route);
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private JPanel buildSidebar() {
        JPanel sb = new JPanel(new BorderLayout());
        sb.setPreferredSize(new Dimension(252, 0));
        sb.setBackground(AppColors.SIDEBAR_BG);
        sb.setBorder(BorderFactory.createMatteBorder(0, 0, 0, 1, AppColors.SIDEBAR_BORDER));

        // Logo header
        JPanel logo = new JPanel(new FlowLayout(FlowLayout.LEFT, 12, 0));
        logo.setOpaque(false);
        logo.setBorder(BorderFactory.createEmptyBorder(20, 16, 18, 16));
        logo.add(new JLabel(AppIcons.of(AppIcons.Name.LOGO, 30, AppColors.PRIMARY)));
        JPanel brandText = new JPanel(new GridLayout(2, 1));
        brandText.setOpaque(false);
        JLabel bn = new JLabel("RentChain ERP");
        bn.setFont(AppFonts.BRAND);
        bn.setForeground(Color.WHITE);
        JLabel bs = new JLabel("Quản lý chuỗi nhà trọ");
        bs.setFont(new Font(AppFonts.FAMILY, Font.PLAIN, 11));
        bs.setForeground(AppColors.SIDEBAR_TEXT_MUTED);
        brandText.add(bn);
        brandText.add(bs);
        logo.add(brandText);

        // Nav list
        JPanel menu = new JPanel();
        menu.setLayout(new BoxLayout(menu, BoxLayout.Y_AXIS));
        menu.setOpaque(false);
        menu.setBorder(BorderFactory.createEmptyBorder(4, 12, 12, 12));

        String lastGroup = "";
        for (Route route : Route.values()) {
            if (!route.isAllowedFor(session.getRole())) continue;
            if (!route.getGroup().equals(lastGroup)) {
                lastGroup = route.getGroup();
                JLabel grp = new JLabel(lastGroup);
                grp.setFont(AppFonts.NAV_GROUP);
                grp.setForeground(AppColors.SIDEBAR_TEXT_MUTED);
                grp.setBorder(BorderFactory.createEmptyBorder(14, 12, 5, 8));
                grp.setAlignmentX(Component.LEFT_ALIGNMENT);
                menu.add(grp);
            }
            JButton btn = createNavButton(route);
            navButtons.put(route, btn);
            menu.add(btn);
            menu.add(Box.createVerticalStrut(2));
        }

        JScrollPane sp = new JScrollPane(menu);
        sp.setBorder(null);
        sp.setOpaque(false);
        sp.getViewport().setOpaque(false);
        sp.getVerticalScrollBar().setUnitIncrement(12);

        // User card footer
        JPanel footer = new JPanel(new BorderLayout(10, 0));
        footer.setBackground(AppColors.SIDEBAR_BG_ELEVATED);
        footer.setBorder(BorderFactory.createEmptyBorder(12, 14, 12, 12));

        JLabel avatar = new JLabel(session.getInitials(), SwingConstants.CENTER) {
            @Override protected void paintComponent(Graphics g) {
                Graphics2D g2 = (Graphics2D) g.create();
                g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
                g2.setColor(AppColors.PRIMARY);
                g2.fillOval(0, 0, getWidth(), getHeight());
                g2.dispose();
                super.paintComponent(g);
            }
        };
        avatar.setPreferredSize(new Dimension(36, 36));
        avatar.setFont(AppFonts.SMALL_BOLD);
        avatar.setForeground(Color.WHITE);

        JPanel uInfo = new JPanel(new GridLayout(2, 1));
        uInfo.setOpaque(false);
        JLabel uName = new JLabel(session.getFullName());
        uName.setFont(AppFonts.SMALL_BOLD);
        uName.setForeground(Color.WHITE);
        JLabel uRole = new JLabel(session.getRoleDisplay());
        uRole.setFont(new Font(AppFonts.FAMILY, Font.PLAIN, 11));
        uRole.setForeground(AppColors.SIDEBAR_TEXT);
        uInfo.add(uName);
        uInfo.add(uRole);

        JButton logoutBtn = new JButton(AppIcons.of(AppIcons.Name.LOGOUT, 16, AppColors.SIDEBAR_TEXT));
        logoutBtn.setToolTipText("Đăng xuất");
        logoutBtn.setBorderPainted(false);
        logoutBtn.setContentAreaFilled(false);
        logoutBtn.setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        logoutBtn.addActionListener(e -> confirmLogout());

        footer.add(avatar, BorderLayout.WEST);
        footer.add(uInfo, BorderLayout.CENTER);
        footer.add(logoutBtn, BorderLayout.EAST);

        sb.add(logo, BorderLayout.NORTH);
        sb.add(sp, BorderLayout.CENTER);
        sb.add(footer, BorderLayout.SOUTH);
        return sb;
    }

    private JButton createNavButton(Route route) {
        JButton b = new JButton(route.getLabel(), AppIcons.of(route.getIcon(), 16, AppColors.SIDEBAR_TEXT));
        b.setHorizontalAlignment(SwingConstants.LEFT);
        b.setIconTextGap(10);
        b.setFont(AppFonts.NAV);
        b.setForeground(AppColors.SIDEBAR_TEXT);
        b.setBackground(AppColors.SIDEBAR_BG);
        b.setBorder(BorderFactory.createEmptyBorder(9, 12, 9, 12));
        b.setFocusPainted(false);
        b.setBorderPainted(false);
        b.setOpaque(true);
        b.setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        b.setMaximumSize(new Dimension(Integer.MAX_VALUE, 38));
        b.setAlignmentX(Component.LEFT_ALIGNMENT);
        b.putClientProperty("JButton.buttonType", "square");
        b.addActionListener(e -> navigateSafe(route));
        return b;
    }

    private void highlightNav(Route active) {
        for (var e : navButtons.entrySet()) {
            boolean isAct = e.getKey() == active;
            JButton b = e.getValue();
            b.setBackground(isAct ? AppColors.SIDEBAR_ACTIVE : AppColors.SIDEBAR_BG);
            b.setForeground(isAct ? Color.WHITE : AppColors.SIDEBAR_TEXT);
            b.setFont(isAct ? AppFonts.NAV_ACTIVE : AppFonts.NAV);
            b.setIcon(AppIcons.of(e.getKey().getIcon(), 16, isAct ? Color.WHITE : AppColors.SIDEBAR_TEXT));
        }
    }

    private JPanel buildHeader() {
        JPanel hdr = new JPanel(new BorderLayout(16, 0)) {
            @Override public void updateUI() {
                super.updateUI();
                setBackground(AppColors.headerBg());
                setBorder(BorderFactory.createCompoundBorder(
                        BorderFactory.createMatteBorder(0, 0, 1, 0, AppColors.border()),
                        BorderFactory.createEmptyBorder(0, 22, 0, 22)));
                if (pageTitleLabel != null) pageTitleLabel.setForeground(AppColors.textPrimary());
            }
        };
        hdr.setPreferredSize(new Dimension(0, 62));
        hdr.setBackground(AppColors.headerBg());
        hdr.setBorder(BorderFactory.createCompoundBorder(
                BorderFactory.createMatteBorder(0, 0, 1, 0, AppColors.border()),
                BorderFactory.createEmptyBorder(0, 22, 0, 22)));

        JPanel left = new JPanel(new FlowLayout(FlowLayout.LEFT, 12, 16));
        left.setOpaque(false);
        pageTitleLabel.setFont(AppFonts.SECTION_TITLE);
        pageTitleLabel.setForeground(AppColors.textPrimary());
        left.add(pageTitleLabel);

        if (!gateway.isLiveDatabase()) {
            JLabel demoTag = new JLabel("DEMO • DỮ LIỆU GIẢ LẬP");
            demoTag.setFont(AppFonts.BADGE);
            demoTag.setForeground(AppColors.WARNING);
            demoTag.setOpaque(true);
            demoTag.setBackground(AppColors.warningBg());
            demoTag.setBorder(BorderFactory.createEmptyBorder(3, 8, 3, 8));
            left.add(demoTag);
        }

        JPanel right = new JPanel(new FlowLayout(FlowLayout.RIGHT, 10, 12));
        right.setOpaque(false);

        if (session.isEmployee()) {
            JLabel brLbl = new JLabel("Cơ sở:");
            brLbl.setFont(AppFonts.SMALL_BOLD);
            brLbl.setForeground(AppColors.textSecondary());
            branchCombo.setPreferredSize(new Dimension(200, 34));
            right.add(brLbl);
            right.add(branchCombo);
        }

        JButton refreshBtn = AppTheme.secondaryButton("Làm mới", AppIcons.Name.REFRESH);
        refreshBtn.addActionListener(e -> navigator.refreshCurrent());

        JButton pwdBtn = AppTheme.secondaryButton("Đổi mật khẩu", AppIcons.Name.KEY);
        pwdBtn.addActionListener(e -> new ChangePasswordDialog(this, gateway, session).setVisible(true));

        updateThemeButton();
        themeToggleBtn.setToolTipText("Chuyển giao diện Sáng / Tối");
        themeToggleBtn.setFocusPainted(false);
        themeToggleBtn.setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        themeToggleBtn.addActionListener(e -> {
            AppTheme.toggleTheme(this);
            updateThemeButton();
            navigator.refreshCurrent();
            repaint();
        });

        right.add(refreshBtn);
        right.add(pwdBtn);
        right.add(themeToggleBtn);

        hdr.add(left, BorderLayout.WEST);
        hdr.add(right, BorderLayout.EAST);
        return hdr;
    }

    private void updateThemeButton() {
        themeToggleBtn.setIcon(AppIcons.of(AppColors.isDark() ? AppIcons.Name.SUN : AppIcons.Name.MOON, 15, AppColors.textSecondary()));
        themeToggleBtn.setText(AppColors.isDark() ? "Sáng" : "Tối");
    }

    private JPanel buildStatusBar() {
        JPanel bar = new JPanel(new BorderLayout()) {
            @Override public void updateUI() {
                super.updateUI();
                setBackground(AppColors.headerBg());
                setBorder(BorderFactory.createCompoundBorder(
                        BorderFactory.createMatteBorder(1, 0, 0, 0, AppColors.border()),
                        BorderFactory.createEmptyBorder(0, 20, 0, 20)));
            }
        };
        bar.setPreferredSize(new Dimension(0, 28));
        bar.setBackground(AppColors.headerBg());
        bar.setBorder(BorderFactory.createCompoundBorder(
                BorderFactory.createMatteBorder(1, 0, 0, 0, AppColors.border()),
                BorderFactory.createEmptyBorder(0, 20, 0, 20)));
        statusMsgLabel.setFont(new Font(AppFonts.FAMILY, Font.PLAIN, 11));
        statusMsgLabel.setForeground(AppColors.textSecondary());

        JLabel right = new JLabel(gateway.getConnectionLabel() + "  |  " + session.getUsername());
        right.setFont(new Font(AppFonts.FAMILY, Font.PLAIN, 11));
        right.setForeground(AppColors.textMuted());

        bar.add(statusMsgLabel, BorderLayout.WEST);
        bar.add(right, BorderLayout.EAST);
        return bar;
    }

    private void confirmLogout() {
        if (DialogUtil.confirm(this, "Đăng xuất", "Bạn muốn đăng xuất khỏi tài khoản " + session.getFullName() + "?")) {
            dispose();
            if (onLogout != null) onLogout.run();
        }
    }
}
