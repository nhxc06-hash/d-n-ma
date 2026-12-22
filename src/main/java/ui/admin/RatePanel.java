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
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.function.Supplier;

/**
 * F03 / UC05: Lich su bang gia phong va don gia dien nuoc (chan chong lan BR05 & giu lich su T04).
 */
public class RatePanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private final Supplier<Long> branchSupplier;

    private final DefaultTableModel roomRateModel = new DefaultTableModel(
            new String[]{"Cơ sở", "Loại phòng", "Giá thuê / tháng", "Hiệu lực từ", "Hết hiệu lực", "Trạng thái"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };
    private final DefaultTableModel utilRateModel = new DefaultTableModel(
            new String[]{"Cơ sở", "Loại tiện ích", "Đơn giá", "Hiệu lực từ", "Hết hiệu lực", "Trạng thái"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };

    public RatePanel(BackendGateway gateway, SessionContext session, Supplier<Long> branchSupplier) {
        this.gateway = gateway;
        this.session = session;
        this.branchSupplier = branchSupplier;

        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Bảng giá phòng & đơn giá điện nước",
                "UC05 • Không sửa giá đã áp dụng; đổi giá điện/nước phải từ ngày mùng 1 đầu tháng (BR05)");
        if (session.isManager()) {
            JButton rBtn = AppTheme.primaryButton("Đặt giá phòng mới", AppIcons.Name.PLUS);
            JButton uBtn = AppTheme.secondaryButton("Đặt giá điện / nước mới", AppIcons.Name.BOLT);
            rBtn.addActionListener(e -> openRoomRateDialog());
            uBtn.addActionListener(e -> openUtilityRateDialog());
            hdr.addAction(uBtn).addAction(rBtn);
        }

        JTable rTable = new JTable(roomRateModel);
        AppTheme.styleTable(rTable);
        rTable.getColumnModel().getColumn(2).setCellRenderer(new CurrencyCellRenderer());
        rTable.getColumnModel().getColumn(5).setCellRenderer(new BadgeCellRenderer());

        JTable uTable = new JTable(utilRateModel);
        AppTheme.styleTable(uTable);
        uTable.getColumnModel().getColumn(2).setCellRenderer(new CurrencyCellRenderer());
        uTable.getColumnModel().getColumn(5).setCellRenderer(new BadgeCellRenderer());

        JTabbedPane tabs = new JTabbedPane();
        JPanel t1 = AppTheme.cardPanel(new BorderLayout());
        t1.add(new JScrollPane(rTable), BorderLayout.CENTER);
        JPanel t2 = AppTheme.cardPanel(new BorderLayout());
        t2.add(new JScrollPane(uTable), BorderLayout.CENTER);
        tabs.addTab("Lịch sử giá phòng", t1);
        tabs.addTab("Lịch sử đơn giá điện & nước", t2);

        add(hdr, BorderLayout.NORTH);
        add(tabs, BorderLayout.CENTER);
    }

    public void refresh() {
        Long bid = branchSupplier.get();
        try {
            roomRateModel.setRowCount(0);
            for (RoomRateDTO rr : gateway.getRoomRates(session, bid)) {
                roomRateModel.addRow(new Object[]{rr.branchName(), rr.roomTypeName(), rr.monthlyPrice(),
                        FormatUtil.date(rr.validFrom()), FormatUtil.date(rr.validTo()),
                        rr.validTo() == null ? "HOẠT ĐỘNG" : "ĐÃ HẾT HẠN"});
            }
            utilRateModel.setRowCount(0);
            for (UtilityRateDTO ur : gateway.getUtilityRates(session, bid)) {
                utilRateModel.addRow(new Object[]{ur.branchName(),
                        ur.utilityType() == UtilityType.ELECTRIC ? "Điện (kWh)" : "Nước (m³)",
                        ur.unitPrice(), FormatUtil.date(ur.validFrom()), FormatUtil.date(ur.validTo()),
                        ur.validTo() == null ? "HOẠT ĐỘNG" : "ĐÃ HẾT HẠN"});
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void openRoomRateDialog() {
        try {
            List<BranchDTO> branches = gateway.getBranches(session);
            List<RoomTypeDTO> types = gateway.getRoomTypes(session);
            JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this), "Thiết lập giá phòng mới", Dialog.ModalityType.APPLICATION_MODAL);
            d.setSize(420, 320);
            d.setLocationRelativeTo(this);
            JComboBox<BranchDTO> brCb = new JComboBox<>(branches.toArray(new BranchDTO[0]));
            JComboBox<RoomTypeDTO> rtCb = new JComboBox<>(types.toArray(new RoomTypeDTO[0]));
            JTextField priceF = new JTextField("3800000");
            JTextField dateF = new JTextField(FormatUtil.date(LocalDate.now().plusDays(1)));

            JPanel form = new JPanel(new GridLayout(8, 1, 0, 4));
            form.setBorder(BorderFactory.createEmptyBorder(16, 22, 10, 22));
            form.add(new JLabel("Cơ sở:")); form.add(brCb);
            form.add(new JLabel("Loại phòng:")); form.add(rtCb);
            form.add(new JLabel("Giá thuê mới / tháng (VNĐ):")); form.add(priceF);
            form.add(new JLabel("Ngày bắt đầu hiệu lực (dd/MM/yyyy):")); form.add(dateF);

            JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 10));
            JButton cancel = AppTheme.secondaryButton("Hủy", null);
            JButton save = AppTheme.primaryButton("Áp dụng giá mới", AppIcons.Name.CHECK);
            cancel.addActionListener(e -> d.dispose());
            save.addActionListener(e -> {
                try {
                    BigDecimal p = ValidationUtil.parseMoney(priceF.getText());
                    LocalDate from = ValidationUtil.parseDate(dateF.getText(), "Ngày hiệu lực");
                    gateway.setRoomRate(session, ((BranchDTO) brCb.getSelectedItem()).id(),
                            ((RoomTypeDTO) rtCb.getSelectedItem()).id(), p, from);
                    DialogUtil.success(d, "Đã cập nhật phiên bản giá phòng mới. Giá cũ được bảo toàn lịch sử.");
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

    private void openUtilityRateDialog() {
        try {
            List<BranchDTO> branches = gateway.getBranches(session);
            JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this), "Thiết lập đơn giá điện / nước mới", Dialog.ModalityType.APPLICATION_MODAL);
            d.setSize(420, 320);
            d.setLocationRelativeTo(this);
            JComboBox<BranchDTO> brCb = new JComboBox<>(branches.toArray(new BranchDTO[0]));
            JComboBox<UtilityType> typeCb = new JComboBox<>(UtilityType.values());
            JTextField priceF = new JTextField("4000");
            LocalDate nextMonth1 = LocalDate.now().withDayOfMonth(1).plusMonths(1);
            JTextField dateF = new JTextField(FormatUtil.date(nextMonth1));

            JPanel form = new JPanel(new GridLayout(8, 1, 0, 4));
            form.setBorder(BorderFactory.createEmptyBorder(16, 22, 10, 22));
            form.add(new JLabel("Cơ sở:")); form.add(brCb);
            form.add(new JLabel("Loại tiện ích:")); form.add(typeCb);
            form.add(new JLabel("Đơn giá mới (VNĐ):")); form.add(priceF);
            form.add(new JLabel("Hiệu lực từ (bắt buộc mùng 1 đầu tháng):")); form.add(dateF);

            JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 10));
            JButton cancel = AppTheme.secondaryButton("Hủy", null);
            JButton save = AppTheme.primaryButton("Lưu đơn giá", AppIcons.Name.CHECK);
            cancel.addActionListener(e -> d.dispose());
            save.addActionListener(e -> {
                try {
                    BigDecimal p = ValidationUtil.parseMoney(priceF.getText());
                    LocalDate from = ValidationUtil.parseDate(dateF.getText(), "Ngày hiệu lực");
                    gateway.setUtilityRate(session, ((BranchDTO) brCb.getSelectedItem()).id(),
                            (UtilityType) typeCb.getSelectedItem(), p, from);
                    DialogUtil.success(d, "Đã thiết lập đơn giá mới. Hóa đơn đã chốt kỳ trước không bị thay đổi (T04).");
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
