package ui;

import ui.components.AsyncTask;
import ui.components.DialogUtil;
import ui.contract.BackendGateway;
import ui.contract.Models.ActorType;
import ui.contract.SessionContext;
import ui.theme.AppColors;
import ui.theme.AppFonts;
import ui.theme.AppIcons;
import ui.theme.AppTheme;

import javax.swing.*;
import java.awt.*;
import java.awt.event.KeyEvent;
import java.util.function.Consumer;

/**
 * Man hinh Dang nhap (UC01) theo thiet ke Split-layout hien dai, ho tro 04 tac nhan A01-A04.
 */
public class LoginDialog extends JFrame {
    private final BackendGateway gateway;
    private final Consumer<SessionContext> onLoginSuccess;

    private ActorType selectedActor = ActorType.STAFF;
    private final JToggleButton staffTab = new JToggleButton("Nhân viên (A01–A03)", true);
    private final JToggleButton tenantTab = new JToggleButton("Khách thuê (A04)");
    private final JTextField usernameField = new JTextField(22);
    private final JPasswordField passwordField = new JPasswordField(22);
    private final JCheckBox showPwdCheck = new JCheckBox("Hiển thị mật khẩu");
    private final JLabel errorLabel = new JLabel(" ");
    private final JButton loginBtn;

    public LoginDialog(BackendGateway gateway, Consumer<SessionContext> onLoginSuccess) {
        this.gateway = gateway;
        this.onLoginSuccess = onLoginSuccess;
        this.loginBtn = AppTheme.primaryButton("Đăng nhập hệ thống", AppIcons.Name.CHECK);

        setTitle("Đăng nhập • Quản lý chuỗi nhà trọ");
        setDefaultCloseOperation(JFrame.EXIT_ON_CLOSE);
        setSize(900, 560);
        setMinimumSize(new Dimension(820, 520));
        setLocationRelativeTo(null);
        setResizable(false);

        JPanel root = new JPanel(new GridLayout(1, 2));
        root.add(buildBrandPanel());
        root.add(buildFormPanel());
        setContentPane(root);

        // Enter submit
        getRootPane().setDefaultButton(loginBtn);
        passwordField.putClientProperty("FlatLaf.style", "showRevealButton: true");
        getRootPane().registerKeyboardAction(e -> dispose(),
                KeyStroke.getKeyStroke(KeyEvent.VK_ESCAPE, 0), JComponent.WHEN_IN_FOCUSED_WINDOW);
    }

    private JPanel buildBrandPanel() {
        JPanel p = new JPanel(new BorderLayout()) {
            @Override protected void paintComponent(Graphics g) {
                super.paintComponent(g);
                Graphics2D g2 = (Graphics2D) g.create();
                g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
                GradientPaint gp = new GradientPaint(0, 0, new Color(0x0F172A), getWidth(), getHeight(), new Color(0x1E3A8A));
                g2.setPaint(gp);
                g2.fillRect(0, 0, getWidth(), getHeight());
                // Subtle decorative rings
                g2.setColor(new Color(255, 255, 255, 16));
                g2.fillOval(-60, getHeight() - 180, 260, 260);
                g2.fillOval(getWidth() - 140, -50, 220, 220);
                g2.dispose();
            }
        };
        p.setBorder(BorderFactory.createEmptyBorder(44, 40, 36, 40));

        JPanel top = new JPanel(new FlowLayout(FlowLayout.LEFT, 10, 0));
        top.setOpaque(false);
        top.add(new JLabel(AppIcons.of(AppIcons.Name.LOGO, 34, AppColors.PRIMARY)));
        JLabel brand = new JLabel("RentChain ERP");
        brand.setFont(new Font(AppFonts.FAMILY, Font.BOLD, 22));
        brand.setForeground(Color.WHITE);
        top.add(brand);

        JPanel center = new JPanel();
        center.setLayout(new BoxLayout(center, BoxLayout.Y_AXIS));
        center.setOpaque(false);
        JLabel headline = new JLabel("<html>Hệ thống Quản lý Vận hành<br/>Chuỗi Nhà Trọ</html>");
        headline.setFont(new Font(AppFonts.FAMILY, Font.BOLD, 26));
        headline.setForeground(Color.WHITE);
        headline.setAlignmentX(Component.LEFT_ALIGNMENT);

        JLabel desc = new JLabel("<html>Quản trị tập trung đa cơ sở: Phòng trọ, Khách thuê, Hợp đồng, Điện nước, Hóa đơn, Thu tiền nhiều đợt và Cổng khách thuê trực tuyến.</html>");
        desc.setFont(AppFonts.BODY);
        desc.setForeground(new Color(0xCBD5E1));
        desc.setAlignmentX(Component.LEFT_ALIGNMENT);

        center.add(Box.createVerticalStrut(36));
        center.add(headline);
        center.add(Box.createVerticalStrut(14));
        center.add(desc);
        center.add(Box.createVerticalStrut(24));

        String[] bullets = {
                "• Phân quyền chặt chẽ 04 tác nhân (A01–A04)",
                "• Tự động tính tiền phòng tháng lẻ & chốt hóa đơn",
                "• Hỗ trợ thu nhiều đợt, kiểm soát công nợ & tiền cọc",
                "• Cổng khách thuê tra cứu & gửi yêu cầu sửa chữa"
        };
        for (String b : bullets) {
            JLabel lbl = new JLabel(b);
            lbl.setFont(AppFonts.SMALL);
            lbl.setForeground(new Color(0xE2E8F0));
            lbl.setBorder(BorderFactory.createEmptyBorder(3, 0, 3, 0));
            lbl.setAlignmentX(Component.LEFT_ALIGNMENT);
            center.add(lbl);
        }

        JLabel footer = new JLabel("Đồ án CSDL • Nhóm 2 – 75DCHT22 • UTT");
        footer.setFont(AppFonts.SMALL);
        footer.setForeground(new Color(0x94A3B8));

        p.add(top, BorderLayout.NORTH);
        p.add(center, BorderLayout.CENTER);
        p.add(footer, BorderLayout.SOUTH);
        return p;
    }

    private JPanel buildFormPanel() {
        JPanel p = new JPanel(new BorderLayout());
        p.setBackground(AppColors.cardBg());
        p.setBorder(BorderFactory.createEmptyBorder(26, 38, 24, 38));

        // Top bar: connection pill + theme toggle
        JPanel topBar = new JPanel(new BorderLayout());
        topBar.setOpaque(false);
        JLabel connLbl = new JLabel(gateway.isLiveDatabase() ? "● Chế độ SQL Server" : "● " + gateway.getConnectionLabel());
        connLbl.setFont(AppFonts.BADGE);
        connLbl.setForeground(gateway.isLiveDatabase() ? AppColors.SUCCESS : AppColors.WARNING);
        JButton themeBtn = new JButton(AppIcons.of(AppColors.isDark() ? AppIcons.Name.SUN : AppIcons.Name.MOON, 15, AppColors.textSecondary()));
        themeBtn.setToolTipText("Đổi giao diện Sáng / Tối");
        themeBtn.setBorderPainted(false);
        themeBtn.setContentAreaFilled(false);
        themeBtn.setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        themeBtn.addActionListener(e -> {
            AppTheme.toggleTheme(this);
            themeBtn.setIcon(AppIcons.of(AppColors.isDark() ? AppIcons.Name.SUN : AppIcons.Name.MOON, 15, AppColors.textSecondary()));
            p.setBackground(AppColors.cardBg());
        });
        topBar.add(connLbl, BorderLayout.WEST);
        topBar.add(themeBtn, BorderLayout.EAST);

        // Main form
        JPanel form = new JPanel();
        form.setLayout(new BoxLayout(form, BoxLayout.Y_AXIS));
        form.setOpaque(false);

        JLabel title = new JLabel("Đăng nhập tài khoản");
        title.setFont(AppFonts.PAGE_TITLE);
        title.setForeground(AppColors.textPrimary());
        title.setAlignmentX(Component.LEFT_ALIGNMENT);

        JLabel sub = new JLabel("Chọn phân hệ tương ứng với vai trò của bạn");
        sub.setFont(AppFonts.SMALL);
        sub.setForeground(AppColors.textSecondary());
        sub.setAlignmentX(Component.LEFT_ALIGNMENT);

        ButtonGroup bg = new ButtonGroup();
        bg.add(staffTab);
        bg.add(tenantTab);
        JPanel roleSwitch = new JPanel(new GridLayout(1, 2, 6, 0));
        roleSwitch.setOpaque(false);
        roleSwitch.setMaximumSize(new Dimension(Integer.MAX_VALUE, 38));
        roleSwitch.setAlignmentX(Component.LEFT_ALIGNMENT);
        roleSwitch.add(staffTab);
        roleSwitch.add(tenantTab);
        staffTab.addActionListener(e -> selectedActor = ActorType.STAFF);
        tenantTab.addActionListener(e -> selectedActor = ActorType.TENANT);

        JLabel uLbl = new JLabel("Tên đăng nhập");
        uLbl.setFont(AppFonts.SMALL_BOLD);
        uLbl.setAlignmentX(Component.LEFT_ALIGNMENT);
        AppTheme.styleField(usernameField, "Nhập tên đăng nhập...");
        usernameField.setMaximumSize(new Dimension(Integer.MAX_VALUE, 40));
        usernameField.setAlignmentX(Component.LEFT_ALIGNMENT);

        JLabel pLbl = new JLabel("Mật khẩu");
        pLbl.setFont(AppFonts.SMALL_BOLD);
        pLbl.setAlignmentX(Component.LEFT_ALIGNMENT);
        AppTheme.styleField(passwordField, "Nhập mật khẩu...");
        passwordField.setMaximumSize(new Dimension(Integer.MAX_VALUE, 40));
        passwordField.setAlignmentX(Component.LEFT_ALIGNMENT);

        showPwdCheck.setOpaque(false);
        showPwdCheck.setFont(AppFonts.SMALL);
        showPwdCheck.setAlignmentX(Component.LEFT_ALIGNMENT);
        showPwdCheck.addActionListener(e -> passwordField.setEchoChar(showPwdCheck.isSelected() ? (char) 0 : '•'));

        errorLabel.setFont(AppFonts.SMALL_BOLD);
        errorLabel.setForeground(AppColors.DANGER);
        errorLabel.setAlignmentX(Component.LEFT_ALIGNMENT);

        loginBtn.setMaximumSize(new Dimension(Integer.MAX_VALUE, 42));
        loginBtn.setAlignmentX(Component.LEFT_ALIGNMENT);
        loginBtn.addActionListener(e -> doLogin());

        form.add(Box.createVerticalStrut(18));
        form.add(title);
        form.add(Box.createVerticalStrut(4));
        form.add(sub);
        form.add(Box.createVerticalStrut(18));
        form.add(roleSwitch);
        form.add(Box.createVerticalStrut(16));
        form.add(uLbl);
        form.add(Box.createVerticalStrut(6));
        form.add(usernameField);
        form.add(Box.createVerticalStrut(14));
        form.add(pLbl);
        form.add(Box.createVerticalStrut(6));
        form.add(passwordField);
        form.add(Box.createVerticalStrut(6));
        form.add(showPwdCheck);
        form.add(Box.createVerticalStrut(6));
        form.add(errorLabel);
        form.add(Box.createVerticalStrut(10));
        form.add(loginBtn);

        // Quick-fill demo accounts (chi hien khi o che do gia lap)
        JPanel demoPanel = new JPanel();
        demoPanel.setLayout(new BoxLayout(demoPanel, BoxLayout.Y_AXIS));
        demoPanel.setOpaque(false);
        boolean sqlDemo = "1".equals(System.getenv("RENTAL_DEMO_LOGIN_HINT"));
        if (!gateway.isLiveDatabase() || sqlDemo) {
            JLabel dLbl = new JLabel(sqlDemo ? "Tài khoản mẫu SQL Server · Mật khẩu: Demo@2026!" : "Chọn nhanh tài khoản kiểm thử Demo (mật khẩu: 123456):");
            dLbl.setFont(AppFonts.SMALL);
            dLbl.setForeground(AppColors.textMuted());
            dLbl.setAlignmentX(Component.LEFT_ALIGNMENT);
            JPanel chips = new JPanel(new FlowLayout(FlowLayout.LEFT, 6, 4));
            chips.setOpaque(false);
            chips.setAlignmentX(Component.LEFT_ALIGNMENT);
            chips.add(quickChip("A01 Admin", ActorType.STAFF, sqlDemo ? "demo_admin" : "admin"));
            chips.add(quickChip("A02 Quản lý", ActorType.STAFF, sqlDemo ? "demo_manager" : "ql_caugiay"));
            chips.add(quickChip("A03 Nhân viên", ActorType.STAFF, sqlDemo ? "demo_staff" : "nv_caugiay"));
            chips.add(quickChip("A04 Khách", ActorType.TENANT, sqlDemo ? "demo_tenant" : "khach_p201"));
            demoPanel.add(Box.createVerticalStrut(8));
            demoPanel.add(dLbl);
            demoPanel.add(chips);
        }

        p.add(topBar, BorderLayout.NORTH);
        p.add(form, BorderLayout.CENTER);
        p.add(demoPanel, BorderLayout.SOUTH);
        return p;
    }

    private JButton quickChip(String label, ActorType actor, String user) {
        JButton b = new JButton(label);
        b.setFont(AppFonts.BADGE);
        b.setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        b.putClientProperty("JButton.buttonType", "roundRect");
        b.addActionListener(e -> {
            selectedActor = actor;
            if (actor == ActorType.STAFF) staffTab.setSelected(true);
            else tenantTab.setSelected(true);
            usernameField.setText(user);
            passwordField.setText("1".equals(System.getenv("RENTAL_DEMO_LOGIN_HINT")) ? "Demo@2026!" : "123456");
            errorLabel.setText(" ");
        });
        return b;
    }

    private void doLogin() {
        String u = usernameField.getText().trim();
        String p = new String(passwordField.getPassword());
        if (u.isEmpty() || p.isEmpty()) {
            errorLabel.setText("Vui lòng nhập đầy đủ tên đăng nhập và mật khẩu.");
            return;
        }
        errorLabel.setText(" ");
        loginBtn.setEnabled(false);
        ActorType actor = selectedActor;
        AsyncTask.run(this,
                () -> actor == ActorType.STAFF ? gateway.loginStaff(u, p) : gateway.loginTenant(u, p),
                session -> {
                    loginBtn.setEnabled(true);
                    dispose();
                    if (onLoginSuccess != null) onLoginSuccess.accept(session);
                },
                ex -> {
                    loginBtn.setEnabled(true);
                    errorLabel.setText(ex.getMessage());
                    if (ex.getMessage() != null && ex.getMessage().contains("CSDL")) {
                        DialogUtil.error(this, ex);
                    }
                });
    }
}
