package ui.admin;

import ui.components.*;
import ui.contract.BackendGateway;
import ui.contract.Models.*;
import ui.contract.ServiceException;
import ui.contract.SessionContext;
import ui.theme.AppIcons;
import ui.theme.AppTheme;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.function.Supplier;

/**
 * F04 / UC06: Ho so khach thue, tim theo CCCD va cap tai khoan Cong khach thue (A04).
 */
public class TenantPanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private final Supplier<Long> branchSupplier;
    private List<TenantDTO> cache = new ArrayList<>();

    private final JTextField searchField = new JTextField(22);
    private final DefaultTableModel model = new DefaultTableModel(
            new String[]{"ID", "CCCD", "Họ và tên", "SĐT", "Quê quán", "Tạm trú", "Tài khoản Portal", "Đang thuê"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };
    private final JTable table = new JTable(model);

    public TenantPanel(BackendGateway gateway, SessionContext session, Supplier<Long> branchSupplier) {
        this.gateway = gateway;
        this.session = session;
        this.branchSupplier = branchSupplier;

        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Hồ sơ khách thuê & cư trú",
                "UC06 • CCCD duy nhất toàn chuỗi; cấp tài khoản Portal cho khách đại diện trước khi lập hợp đồng");
        if (session.isManager() || session.isStaff()) {
            JButton editBtn = AppTheme.secondaryButton("Sửa / Cấp tài khoản", AppIcons.Name.KEY);
            JButton addBtn = AppTheme.primaryButton("Thêm khách thuê", AppIcons.Name.PLUS);
            editBtn.addActionListener(e -> {
                int row = table.getSelectedRow();
                if (row < 0) { DialogUtil.warning(this, "Vui lòng chọn một khách thuê."); return; }
                openForm(cache.get(table.convertRowIndexToModel(row)));
            });
            addBtn.addActionListener(e -> openForm(null));
            hdr.addAction(editBtn).addAction(addBtn);
        }

        JPanel toolbar = AppTheme.cardPanel(new FlowLayout(FlowLayout.LEFT, 10, 0));
        AppTheme.styleField(searchField, "Tìm theo CCCD, họ tên hoặc SĐT...");
        searchField.addActionListener(e -> refresh());
        JButton sBtn = AppTheme.secondaryButton("Tìm kiếm", AppIcons.Name.SEARCH);
        sBtn.addActionListener(e -> refresh());
        toolbar.add(searchField);
        toolbar.add(sBtn);

        AppTheme.styleTable(table);
        table.getColumnModel().getColumn(0).setMaxWidth(60);
        table.getColumnModel().getColumn(5).setCellRenderer(new BadgeCellRenderer());
        table.getColumnModel().getColumn(7).setCellRenderer(new BadgeCellRenderer());

        JPanel card = AppTheme.cardPanel(new BorderLayout(0, 10));
        card.add(new JScrollPane(table), BorderLayout.CENTER);

        JPanel body = new JPanel(new BorderLayout(0, 12));
        body.setOpaque(false);
        body.add(toolbar, BorderLayout.NORTH);
        body.add(card, BorderLayout.CENTER);

        add(hdr, BorderLayout.NORTH);
        add(body, BorderLayout.CENTER);
    }

    public void refresh() {
        try {
            cache = gateway.getTenants(session, branchSupplier.get(), searchField.getText());
            model.setRowCount(0);
            for (TenantDTO t : cache) {
                model.addRow(new Object[]{
                        t.id(), t.citizenId(), t.fullName(), t.phone(),
                        t.hometown() == null ? "—" : t.hometown(),
                        t.tempResidenceStatus(),
                        t.username() == null ? "Chưa cấp" : (t.username() + (t.portalActive() ? " (Đã kích hoạt)" : " (Chờ HĐ)")),
                        t.hasActiveContract() ? "HIỆU LỰC" : "CHƯA THUÊ"
                });
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void openForm(TenantDTO existing) {
        try {
            List<BranchDTO> branches = gateway.getBranches(session);
            if (branches.isEmpty()) { DialogUtil.warning(this, "Không có cơ sở được phân công."); return; }

            JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this),
                    existing == null ? "Thêm hồ sơ khách thuê" : "Cập nhật khách " + existing.fullName(),
                    Dialog.ModalityType.APPLICATION_MODAL);
            d.setSize(490, 560);
            d.setLocationRelativeTo(this);

            JComboBox<BranchDTO> brCb = new JComboBox<>(branches.toArray(new BranchDTO[0]));
            JTextField cccdF = new JTextField(existing != null ? existing.citizenId() : "");
            cccdF.setEnabled(existing == null);
            JTextField nameF = new JTextField(existing != null ? existing.fullName() : "");
            JTextField phoneF = new JTextField(existing != null ? existing.phone() : "");
            JComboBox<String> genderCb = new JComboBox<>(new String[]{"Nam", "Nữ", "Khác"});
            if (existing != null && existing.gender() != null) genderCb.setSelectedItem(existing.gender());
            JTextField dobF = new JTextField(existing != null && existing.dob() != null ? FormatUtil.date(existing.dob()) : "01/01/2000");
            JTextField homeF = new JTextField(existing != null && existing.hometown() != null ? existing.hometown() : "");
            JComboBox<String> resCb = new JComboBox<>(new String[]{"PENDING", "REGISTERED"});
            if (existing != null) resCb.setSelectedItem(existing.tempResidenceStatus());

            JTextField userF = new JTextField(existing != null && existing.username() != null ? existing.username() : "");
            JPasswordField pwdF = new JPasswordField();
            AppTheme.styleField(pwdF, "Mật khẩu ban đầu (tối thiểu 6 ký tự)");

            JPanel form = new JPanel(new GridLayout(0, 2, 10, 8));
            form.setBorder(BorderFactory.createEmptyBorder(16, 20, 10, 20));
            form.add(new JLabel("Cơ sở thao tác:")); form.add(brCb);
            form.add(new JLabel("Số CCCD (12 số):")); form.add(cccdF);
            form.add(new JLabel("Họ và tên:")); form.add(nameF);
            form.add(new JLabel("Số điện thoại:")); form.add(phoneF);
            form.add(new JLabel("Giới tính:")); form.add(genderCb);
            form.add(new JLabel("Ngày sinh (dd/MM/yyyy):")); form.add(dobF);
            form.add(new JLabel("Quê quán:")); form.add(homeF);
            form.add(new JLabel("Trạng thái tạm trú:")); form.add(resCb);
            form.add(new JLabel("Username Portal (A04):")); form.add(userF);
            form.add(new JLabel("Mật khẩu Portal:")); form.add(pwdF);

            JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 12));
            JButton cancel = AppTheme.secondaryButton("Hủy", null);
            JButton save = AppTheme.primaryButton("Lưu hồ sơ", AppIcons.Name.CHECK);
            cancel.addActionListener(e -> d.dispose());
            save.addActionListener(e -> {
                try {
                    if (!ValidationUtil.isValidCitizenId(cccdF.getText())) {
                        throw new IllegalArgumentException("CCCD phải gồm đúng 12 chữ số.");
                    }
                    if (ValidationUtil.isBlank(nameF.getText()) || !ValidationUtil.isValidPhone(phoneF.getText())) {
                        throw new IllegalArgumentException("Vui lòng nhập họ tên và số điện thoại hợp lệ.");
                    }
                    LocalDate dob = ValidationUtil.parseDate(dobF.getText(), "Ngày sinh");
                    String u = userF.getText().trim();
                    String pw = new String(pwdF.getPassword());
                    TenantDTO dto = new TenantDTO(existing == null ? 0 : existing.id(),
                            cccdF.getText().trim(), u.isEmpty() ? null : u,
                            nameF.getText().trim(), phoneF.getText().trim(),
                            (String) genderCb.getSelectedItem(), dob, homeF.getText().trim(),
                            (String) resCb.getSelectedItem(), existing != null && existing.portalActive(),
                            existing != null && existing.hasActiveContract(), null);
                    gateway.saveTenant(session, ((BranchDTO) brCb.getSelectedItem()).id(), dto, u.isEmpty() ? null : u, pw.isEmpty() ? null : pw);
                    DialogUtil.success(d, "Đã lưu hồ sơ khách thuê.");
                    d.dispose();
                    refresh();
                } catch (Exception ex) {
                    DialogUtil.error(d, ex);
                }
            });
            btns.add(cancel); btns.add(save);
            d.setLayout(new BorderLayout());
            d.add(form, BorderLayout.CENTER);
            d.add(btns, BorderLayout.SOUTH);
            d.setVisible(true);
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }
}
