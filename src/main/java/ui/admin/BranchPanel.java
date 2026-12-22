package ui.admin;

import ui.components.*;
import ui.contract.BackendGateway;
import ui.contract.Models.BranchDTO;
import ui.contract.ServiceException;
import ui.contract.SessionContext;
import ui.theme.AppIcons;
import ui.theme.AppTheme;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.util.ArrayList;
import java.util.List;

/**
 * F02 / UC03: Quan ly co so tro (chi A01 - ADMIN).
 */
public class BranchPanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private List<BranchDTO> cache = new ArrayList<>();

    private final DefaultTableModel model = new DefaultTableModel(
            new String[]{"ID", "Mã cơ sở", "Tên cơ sở", "Địa chỉ", "Số điện thoại", "Trạng thái"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };
    private final JTable table = new JTable(model);

    public BranchPanel(BackendGateway gateway, SessionContext session) {
        this.gateway = gateway;
        this.session = session;
        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Quản lý cơ sở trọ",
                "UC03 • Thêm mới, cập nhật hoặc tạm ngừng cơ sở (không xóa dữ liệu lịch sử)");
        JButton addBtn = AppTheme.primaryButton("Thêm cơ sở", AppIcons.Name.PLUS);
        JButton editBtn = AppTheme.secondaryButton("Sửa / Đổi trạng thái", null);
        addBtn.addActionListener(e -> openForm(null));
        editBtn.addActionListener(e -> {
            int row = table.getSelectedRow();
            if (row < 0) { DialogUtil.warning(this, "Vui lòng chọn một cơ sở."); return; }
            openForm(cache.get(table.convertRowIndexToModel(row)));
        });
        hdr.addAction(editBtn).addAction(addBtn);

        AppTheme.styleTable(table);
        table.getColumnModel().getColumn(0).setMaxWidth(60);
        table.getColumnModel().getColumn(1).setMaxWidth(110);
        table.getColumnModel().getColumn(5).setCellRenderer(new BadgeCellRenderer());

        JPanel card = AppTheme.cardPanel(new BorderLayout());
        card.add(new JScrollPane(table), BorderLayout.CENTER);
        add(hdr, BorderLayout.NORTH);
        add(card, BorderLayout.CENTER);
    }

    public void refresh() {
        try {
            cache = gateway.getBranches(session);
            model.setRowCount(0);
            for (BranchDTO b : cache) {
                model.addRow(new Object[]{b.id(), b.code(), b.name(), b.address(), b.phone(),
                        b.active() ? "HOẠT ĐỘNG" : "TẠM NGỪNG"});
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void openForm(BranchDTO existing) {
        JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this),
                existing == null ? "Thêm cơ sở trọ mới" : "Cập nhật cơ sở " + existing.code(),
                Dialog.ModalityType.APPLICATION_MODAL);
        d.setSize(460, 360);
        d.setLocationRelativeTo(this);

        JTextField codeF = new JTextField(existing != null ? existing.code() : "");
        codeF.setEnabled(existing == null);
        JTextField nameF = new JTextField(existing != null ? existing.name() : "");
        JTextField addrF = new JTextField(existing != null ? existing.address() : "");
        JTextField phoneF = new JTextField(existing != null ? existing.phone() : "");
        JCheckBox activeChk = new JCheckBox("Đang hoạt động", existing == null || existing.active());

        JPanel form = new JPanel(new GridLayout(9, 1, 0, 5));
        form.setBorder(BorderFactory.createEmptyBorder(18, 22, 12, 22));
        form.add(new JLabel("Mã cơ sở (duy nhất toàn chuỗi):")); form.add(codeF);
        form.add(new JLabel("Tên cơ sở:")); form.add(nameF);
        form.add(new JLabel("Địa chỉ:")); form.add(addrF);
        form.add(new JLabel("Số điện thoại:")); form.add(phoneF);
        form.add(activeChk);

        JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 12));
        JButton cancel = AppTheme.secondaryButton("Hủy", null);
        JButton save = AppTheme.primaryButton("Lưu cơ sở", AppIcons.Name.CHECK);
        cancel.addActionListener(e -> d.dispose());
        save.addActionListener(e -> {
            if (ValidationUtil.isBlank(codeF.getText()) || ValidationUtil.isBlank(nameF.getText())
                    || ValidationUtil.isBlank(addrF.getText()) || !ValidationUtil.isValidPhone(phoneF.getText())) {
                DialogUtil.warning(d, "Vui lòng nhập đầy đủ mã, tên, địa chỉ và SĐT hợp lệ (bắt đầu bằng 0).");
                return;
            }
            BranchDTO dto = new BranchDTO(existing == null ? 0 : existing.id(), codeF.getText().trim(),
                    nameF.getText().trim(), addrF.getText().trim(), phoneF.getText().trim(), activeChk.isSelected());
            try {
                gateway.saveBranch(session, dto);
                DialogUtil.success(d, "Đã lưu thông tin cơ sở.");
                d.dispose();
                refresh();
            } catch (ServiceException ex) {
                DialogUtil.error(d, ex);
            }
        });
        btns.add(cancel); btns.add(save);
        d.setLayout(new BorderLayout());
        d.add(form, BorderLayout.CENTER);
        d.add(btns, BorderLayout.SOUTH);
        d.setVisible(true);
    }
}
