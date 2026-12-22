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
import java.util.*;
import java.util.List;
import java.util.stream.Collectors;

/**
 * F01 / UC02: Quan ly tai khoan va phan quyen nhan vien (chi A01 - ADMIN).
 */
public class StaffPanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private List<StaffUserDTO> cache = new ArrayList<>();
    private List<BranchDTO> branches = new ArrayList<>();

    private final DefaultTableModel model = new DefaultTableModel(
            new String[]{"ID", "Username", "Họ và tên", "SĐT", "Vai trò", "Cơ sở phân công", "Trạng thái"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };
    private final JTable table = new JTable(model);

    public StaffPanel(BackendGateway gateway, SessionContext session) {
        this.gateway = gateway;
        this.session = session;
        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Tài khoản & phân quyền nhân viên",
                "UC02 • Cấp tài khoản, gán vai trò A01–A03 và phân công phạm vi cơ sở (không xóa tài khoản)");
        JButton editBtn = AppTheme.secondaryButton("Cập nhật / Phân cơ sở", null);
        JButton addBtn = AppTheme.primaryButton("Thêm nhân viên", AppIcons.Name.PLUS);
        editBtn.addActionListener(e -> {
            int row = table.getSelectedRow();
            if (row < 0) { DialogUtil.warning(this, "Vui lòng chọn một nhân viên."); return; }
            openForm(cache.get(table.convertRowIndexToModel(row)));
        });
        addBtn.addActionListener(e -> openForm(null));
        hdr.addAction(editBtn).addAction(addBtn);

        AppTheme.styleTable(table);
        table.getColumnModel().getColumn(0).setMaxWidth(60);
        table.getColumnModel().getColumn(6).setCellRenderer(new BadgeCellRenderer());

        JPanel card = AppTheme.cardPanel(new BorderLayout());
        card.add(new JScrollPane(table), BorderLayout.CENTER);
        add(hdr, BorderLayout.NORTH);
        add(card, BorderLayout.CENTER);
    }

    public void refresh() {
        try {
            branches = gateway.getBranches(session);
            Map<Long, String> bMap = branches.stream().collect(Collectors.toMap(BranchDTO::id, BranchDTO::name));
            cache = gateway.getStaffUsers(session);
            model.setRowCount(0);
            for (StaffUserDTO s : cache) {
                String bNames = s.branchIds().stream().map(id -> bMap.getOrDefault(id, "#" + id)).collect(Collectors.joining(", "));
                model.addRow(new Object[]{s.id(), s.username(), s.fullName(), s.phone(),
                        FormatUtil.roleLabel(s.role()), bNames, s.active() ? "HOẠT ĐỘNG" : "KHÓA"});
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void openForm(StaffUserDTO existing) {
        JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this),
                existing == null ? "Thêm tài khoản nhân viên" : "Cập nhật " + existing.username(),
                Dialog.ModalityType.APPLICATION_MODAL);
        d.setSize(480, 490);
        d.setLocationRelativeTo(this);

        JTextField userF = new JTextField(existing != null ? existing.username() : "");
        userF.setEnabled(existing == null);
        JPasswordField pwdF = new JPasswordField();
        AppTheme.styleField(pwdF, existing == null ? "Tối thiểu 6 ký tự" : "Để trống nếu giữ nguyên");
        JTextField nameF = new JTextField(existing != null ? existing.fullName() : "");
        JTextField phoneF = new JTextField(existing != null ? existing.phone() : "");
        JComboBox<Role> roleCb = new JComboBox<>(new Role[]{Role.ADMIN, Role.MANAGER, Role.STAFF});
        if (existing != null) roleCb.setSelectedItem(existing.role());
        JCheckBox activeChk = new JCheckBox("Tài khoản đang hoạt động", existing == null || existing.active());

        JPanel brPanel = new JPanel(new GridLayout(0, 1, 0, 2));
        brPanel.setBorder(BorderFactory.createTitledBorder("Cơ sở được phân công (BR01)"));
        Map<Long, JCheckBox> brChecks = new LinkedHashMap<>();
        for (BranchDTO b : branches) {
            JCheckBox cb = new JCheckBox(b.code() + " - " + b.name(),
                    existing != null && existing.branchIds().contains(b.id()));
            brChecks.put(b.id(), cb);
            brPanel.add(cb);
        }

        JPanel form = new JPanel();
        form.setLayout(new BoxLayout(form, BoxLayout.Y_AXIS));
        form.setBorder(BorderFactory.createEmptyBorder(16, 22, 10, 22));
        addRow(form, "Tên đăng nhập:", userF);
        addRow(form, existing == null ? "Mật khẩu ban đầu:" : "Mật khẩu mới (tùy chọn):", pwdF);
        addRow(form, "Họ và tên:", nameF);
        addRow(form, "Số điện thoại:", phoneF);
        addRow(form, "Vai trò:", roleCb);
        form.add(Box.createVerticalStrut(6));
        activeChk.setAlignmentX(Component.LEFT_ALIGNMENT);
        form.add(activeChk);
        form.add(Box.createVerticalStrut(8));
        brPanel.setAlignmentX(Component.LEFT_ALIGNMENT);
        form.add(brPanel);

        JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 10));
        JButton cancel = AppTheme.secondaryButton("Hủy", null);
        JButton save = AppTheme.primaryButton("Lưu tài khoản", AppIcons.Name.CHECK);
        cancel.addActionListener(e -> d.dispose());
        save.addActionListener(e -> {
            List<Long> assigned = brChecks.entrySet().stream().filter(en -> en.getValue().isSelected()).map(Map.Entry::getKey).toList();
            if (ValidationUtil.isBlank(userF.getText()) || ValidationUtil.isBlank(nameF.getText())) {
                DialogUtil.warning(d, "Vui lòng nhập username và họ tên.");
                return;
            }
            if (roleCb.getSelectedItem() != Role.ADMIN && assigned.isEmpty()) {
                DialogUtil.warning(d, "Quản lý và Nhân viên cần được phân công ít nhất 1 cơ sở.");
                return;
            }
            try {
                StaffUserDTO dto = new StaffUserDTO(existing == null ? 0 : existing.id(), userF.getText().trim(),
                        nameF.getText().trim(), phoneF.getText().trim(), (Role) roleCb.getSelectedItem(),
                        activeChk.isSelected(), assigned);
                gateway.saveStaff(session, dto, new String(pwdF.getPassword()));
                DialogUtil.success(d, "Đã lưu tài khoản nhân viên.");
                d.dispose();
                refresh();
            } catch (ServiceException ex) {
                DialogUtil.error(d, ex);
            }
        });
        btns.add(cancel); btns.add(save);
        d.setLayout(new BorderLayout());
        d.add(new JScrollPane(form), BorderLayout.CENTER);
        d.add(btns, BorderLayout.SOUTH);
        d.setVisible(true);
    }

    private void addRow(JPanel parent, String label, JComponent field) {
        JLabel l = new JLabel(label);
        l.setAlignmentX(Component.LEFT_ALIGNMENT);
        field.setMaximumSize(new Dimension(Integer.MAX_VALUE, 34));
        field.setAlignmentX(Component.LEFT_ALIGNMENT);
        parent.add(l);
        parent.add(Box.createVerticalStrut(3));
        parent.add(field);
        parent.add(Box.createVerticalStrut(6));
    }
}
