package ui.admin;

import ui.components.*;
import ui.contract.BackendGateway;
import ui.contract.Models.CalcMethod;
import ui.contract.Models.ServiceDTO;
import ui.contract.ServiceException;
import ui.contract.SessionContext;
import ui.theme.AppIcons;
import ui.theme.AppTheme;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

/**
 * F03 / UC05 (A2): Quan ly danh muc dich vu dung chung (chi A01 - ADMIN).
 */
public class ServicePanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private List<ServiceDTO> cache = new ArrayList<>();

    private final DefaultTableModel model = new DefaultTableModel(
            new String[]{"ID", "Mã", "Tên dịch vụ", "Đơn vị", "Đơn giá mặc định", "Cách tính", "Trạng thái"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };
    private final JTable table = new JTable(model);

    public ServicePanel(BackendGateway gateway, SessionContext session) {
        this.gateway = gateway;
        this.session = session;
        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Danh mục dịch vụ dùng chung",
                "UC05 • Thay đổi giá mặc định không ảnh hưởng đơn giá đã chốt trên hợp đồng cũ");
        JButton editBtn = AppTheme.secondaryButton("Sửa dịch vụ", null);
        JButton addBtn = AppTheme.primaryButton("Thêm dịch vụ", AppIcons.Name.PLUS);
        editBtn.addActionListener(e -> {
            int row = table.getSelectedRow();
            if (row < 0) { DialogUtil.warning(this, "Vui lòng chọn dịch vụ."); return; }
            openForm(cache.get(table.convertRowIndexToModel(row)));
        });
        addBtn.addActionListener(e -> openForm(null));
        hdr.addAction(editBtn).addAction(addBtn);

        AppTheme.styleTable(table);
        table.getColumnModel().getColumn(0).setMaxWidth(60);
        table.getColumnModel().getColumn(4).setCellRenderer(new CurrencyCellRenderer());
        table.getColumnModel().getColumn(6).setCellRenderer(new BadgeCellRenderer());

        JPanel card = AppTheme.cardPanel(new BorderLayout());
        card.add(new JScrollPane(table), BorderLayout.CENTER);
        add(hdr, BorderLayout.NORTH);
        add(card, BorderLayout.CENTER);
    }

    public void refresh() {
        try {
            cache = gateway.getServices(session);
            model.setRowCount(0);
            for (ServiceDTO s : cache) {
                model.addRow(new Object[]{s.id(), s.code(), s.name(), s.unit(), s.defaultPrice(),
                        s.calcMethod() == CalcMethod.PER_ROOM ? "Theo phòng" : "Theo người",
                        s.active() ? "HOẠT ĐỘNG" : "NGỪNG"});
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void openForm(ServiceDTO existing) {
        JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this),
                existing == null ? "Thêm dịch vụ mới" : "Cập nhật dịch vụ " + existing.code(),
                Dialog.ModalityType.APPLICATION_MODAL);
        d.setSize(440, 400);
        d.setLocationRelativeTo(this);

        JTextField codeF = new JTextField(existing != null ? existing.code() : "");
        codeF.setEnabled(existing == null);
        JTextField nameF = new JTextField(existing != null ? existing.name() : "");
        JTextField unitF = new JTextField(existing != null ? existing.unit() : "phòng");
        JTextField priceF = new JTextField(existing != null ? existing.defaultPrice().toPlainString() : "0");
        JComboBox<CalcMethod> methodCb = new JComboBox<>(CalcMethod.values());
        if (existing != null) methodCb.setSelectedItem(existing.calcMethod());
        JCheckBox activeChk = new JCheckBox("Đang áp dụng", existing == null || existing.active());

        JPanel form = new JPanel(new GridLayout(11, 1, 0, 4));
        form.setBorder(BorderFactory.createEmptyBorder(16, 22, 10, 22));
        form.add(new JLabel("Mã dịch vụ:")); form.add(codeF);
        form.add(new JLabel("Tên dịch vụ:")); form.add(nameF);
        form.add(new JLabel("Đơn vị tính:")); form.add(unitF);
        form.add(new JLabel("Đơn giá mặc định (VNĐ):")); form.add(priceF);
        form.add(new JLabel("Cách tính (PER_ROOM / PER_PERSON):")); form.add(methodCb);
        form.add(activeChk);

        JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 10));
        JButton cancel = AppTheme.secondaryButton("Hủy", null);
        JButton save = AppTheme.primaryButton("Lưu dịch vụ", AppIcons.Name.CHECK);
        cancel.addActionListener(e -> d.dispose());
        save.addActionListener(e -> {
            try {
                if (ValidationUtil.isBlank(codeF.getText()) || ValidationUtil.isBlank(nameF.getText())) {
                    throw new IllegalArgumentException("Vui lòng nhập mã và tên dịch vụ.");
                }
                BigDecimal price = ValidationUtil.parseMoney(priceF.getText());
                if (price.signum() < 0) throw new IllegalArgumentException("Đơn giá không được âm.");
                gateway.saveService(session, new ServiceDTO(existing == null ? 0 : existing.id(),
                        codeF.getText().trim(), nameF.getText().trim(), unitF.getText().trim(),
                        price, (CalcMethod) methodCb.getSelectedItem(), activeChk.isSelected()));
                DialogUtil.success(d, "Đã lưu danh mục dịch vụ.");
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
    }
}
