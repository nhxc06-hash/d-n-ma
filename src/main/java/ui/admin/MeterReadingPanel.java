package ui.admin;

import ui.components.*;
import ui.contract.BackendGateway;
import ui.contract.Models.*;
import ui.contract.ServiceException;
import ui.contract.SessionContext;
import ui.theme.AppColors;
import ui.theme.AppFonts;
import ui.theme.AppIcons;
import ui.theme.AppTheme;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;
import java.util.function.Supplier;

/**
 * F06 / UC09: Ghi nhanh chi so dien nuoc dinh ky (chan chi so giam T03, ho tro thay cong to).
 */
public class MeterReadingPanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private final Supplier<Long> branchSupplier;
    private List<MeterReadingDTO> cache = new ArrayList<>();

    private final JComboBox<Integer> monthCb = new JComboBox<>(new Integer[]{1,2,3,4,5,6,7,8,9,10,11,12});
    private final JSpinner yearSp = new JSpinner(new SpinnerNumberModel(java.time.LocalDate.now().getYear(), 2020, 2100, 1));
    private final DefaultTableModel model = new DefaultTableModel(
            new String[]{"Cơ sở", "Phòng", "Khách thuê", "Điện cũ", "Điện mới", "Tiêu thụ (kWh)", "Nước cũ", "Nước mới", "Tiêu thụ (m³)", "Hóa đơn"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };
    private final JTable table = new JTable(model);

    public MeterReadingPanel(BackendGateway gateway, SessionContext session, Supplier<Long> branchSupplier) {
        this.gateway = gateway;
        this.session = session;
        this.branchSupplier = branchSupplier;
        monthCb.setSelectedItem(java.time.LocalDate.now().getMonthValue());

        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Ghi chỉ số điện / nước định kỳ",
                "UC09 • Chỉ số mới >= chỉ số kỳ trước (BR06 / T03). Hỗ trợ thay công tơ kèm ghi chú bắt buộc");
        JButton addBtn = AppTheme.primaryButton("Ghi chỉ số kỳ mới", AppIcons.Name.PLUS);
        JButton editBtn = AppTheme.secondaryButton("Sửa kỳ chưa chốt", AppIcons.Name.BOLT);
        addBtn.addActionListener(e -> openRecordDialog(null));
        editBtn.addActionListener(e -> {
            int r = table.getSelectedRow();
            if (r < 0) { DialogUtil.warning(this, "Vui lòng chọn một dòng chỉ số."); return; }
            MeterReadingDTO mr = cache.get(table.convertRowIndexToModel(r));
            if (mr.hasActiveInvoice()) {
                DialogUtil.warning(this, "Kỳ này đã chốt hóa đơn nên không thể sửa chỉ số (BR12).");
                return;
            }
            openRecordDialog(mr);
        });
        hdr.addAction(editBtn).addAction(addBtn);

        JPanel toolbar = AppTheme.cardPanel(new FlowLayout(FlowLayout.LEFT, 10, 0));
        toolbar.add(new JLabel("Kỳ tháng:"));
        toolbar.add(monthCb);
        toolbar.add(new JLabel("Năm:"));
        toolbar.add(yearSp);
        JButton loadBtn = AppTheme.secondaryButton("Xem kỳ", AppIcons.Name.SEARCH);
        loadBtn.addActionListener(e -> refresh());
        monthCb.addActionListener(e -> refresh());
        yearSp.addChangeListener(e -> refresh());
        toolbar.add(loadBtn);

        AppTheme.styleTable(table);
        table.getColumnModel().getColumn(9).setCellRenderer(new BadgeCellRenderer());

        JPanel card = AppTheme.cardPanel(new BorderLayout());
        card.add(new JScrollPane(table), BorderLayout.CENTER);

        JPanel body = new JPanel(new BorderLayout(0, 12));
        body.setOpaque(false);
        body.add(toolbar, BorderLayout.NORTH);
        body.add(card, BorderLayout.CENTER);

        add(hdr, BorderLayout.NORTH);
        add(body, BorderLayout.CENTER);
    }

    public void refresh() {
        int m = (int) monthCb.getSelectedItem();
        int y = (int) yearSp.getValue();
        try {
            cache = gateway.getMeterReadings(session, branchSupplier.get(), y, m);
            model.setRowCount(0);
            for (MeterReadingDTO mr : cache) {
                model.addRow(new Object[]{
                        mr.branchName(), mr.roomCode(), mr.tenantName(),
                        FormatUtil.number(mr.elecOld()), FormatUtil.number(mr.elecNew()), FormatUtil.number(mr.elecUsage()),
                        FormatUtil.number(mr.waterOld()), FormatUtil.number(mr.waterNew()), FormatUtil.number(mr.waterUsage()),
                        mr.hasActiveInvoice() ? "ĐÃ CHỐT" : "CHƯA CHỐT"
                });
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void openRecordDialog(MeterReadingDTO editing) {
        try {
            boolean isEdit = editing != null;
            int y = isEdit ? editing.billingYear() : (int) yearSp.getValue();
            int m = isEdit ? editing.billingMonth() : (int) monthCb.getSelectedItem();
            List<ContractDTO> active = gateway.getContracts(session, branchSupplier.get(), ContractStatus.ACTIVE);

            JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this),
                    (isEdit ? "Sửa" : "Ghi") + " chỉ số điện nước – Kỳ " + FormatUtil.period(m, y),
                    Dialog.ModalityType.APPLICATION_MODAL);
            d.setSize(500, 490);
            d.setLocationRelativeTo(this);

            JComboBox<ContractDTO> ctCb = new JComboBox<>(active.toArray(new ContractDTO[0]));
            JLabel prevLbl = new JLabel("—");
            prevLbl.setFont(AppFonts.SMALL_BOLD);
            prevLbl.setForeground(AppColors.INFO);

            JTextField eNewF = new JTextField(isEdit ? editing.elecNew().toPlainString() : "");
            JTextField wNewF = new JTextField(isEdit ? editing.waterNew().toPlainString() : "");
            JCheckBox replaceChk = new JCheckBox("Có thay đồng hồ / công tơ trong kỳ");
            JTextField eRepF = new JTextField("0");
            JTextField wRepF = new JTextField("0");
            JTextField eResetF = new JTextField();
            JTextField wResetF = new JTextField();
            JTextField noteF = new JTextField(isEdit && editing.note() != null ? editing.note() : "");

            eRepF.setEnabled(false); wRepF.setEnabled(false);
            eResetF.setEnabled(false); wResetF.setEnabled(false);
            replaceChk.addActionListener(e -> {
                boolean on = replaceChk.isSelected();
                eRepF.setEnabled(on); wRepF.setEnabled(on);
                eResetF.setEnabled(on); wResetF.setEnabled(on);
            });

            if (isEdit) {
                active.stream().filter(c -> c.id() == editing.contractId()).findFirst().ifPresent(ctCb::setSelectedItem);
                ctCb.setEnabled(false);
            }

            final BigDecimal[] prevVals = {BigDecimal.ZERO, BigDecimal.ZERO};
            Runnable loadPrev = () -> {
                ContractDTO sel = (ContractDTO) ctCb.getSelectedItem();
                if (sel == null) return;
                try {
                    BigDecimal[] p = gateway.getPreviousMeterReading(session, sel.id(), y, m);
                    prevVals[0] = p[0]; prevVals[1] = p[1];
                    prevLbl.setText("Điện cũ: " + FormatUtil.number(p[0]) + " kWh  |  Nước cũ: " + FormatUtil.number(p[1]) + " m³");
                } catch (ServiceException ex) {
                    prevLbl.setText("Không tải được kỳ trước");
                }
            };
            ctCb.addActionListener(e -> loadPrev.run());
            loadPrev.run();

            JPanel form = new JPanel(new GridLayout(0, 2, 10, 8));
            form.setBorder(BorderFactory.createEmptyBorder(16, 22, 10, 22));
            form.add(new JLabel("Hợp đồng / Phòng:")); form.add(ctCb);
            form.add(new JLabel("Chỉ số đầu kỳ:")); form.add(prevLbl);
            form.add(new JLabel("Chỉ số điện mới (kWh):")); form.add(eNewF);
            form.add(new JLabel("Chỉ số nước mới (m³):")); form.add(wNewF);
            form.add(new JLabel("Thay công tơ:")); form.add(replaceChk);
            form.add(new JLabel("Điện đã dùng công tơ cũ:")); form.add(eRepF);
            form.add(new JLabel("Chỉ số đầu công tơ điện mới:")); form.add(eResetF);
            form.add(new JLabel("Nước đã dùng đồng hồ cũ:")); form.add(wRepF);
            form.add(new JLabel("Chỉ số đầu đồng hồ nước mới:")); form.add(wResetF);
            form.add(new JLabel("Ghi chú:")); form.add(noteF);

            JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 12));
            JButton cancel = AppTheme.secondaryButton("Hủy", null);
            JButton save = AppTheme.primaryButton("Lưu chỉ số", AppIcons.Name.CHECK);
            cancel.addActionListener(e -> d.dispose());
            save.addActionListener(e -> {
                try {
                    ContractDTO sel = (ContractDTO) ctCb.getSelectedItem();
                    if (sel == null) throw new IllegalArgumentException("Không có hợp đồng ACTIVE.");
                    BigDecimal eNew = ValidationUtil.parseDecimal(eNewF.getText(), "chỉ số điện mới");
                    BigDecimal wNew = ValidationUtil.parseDecimal(wNewF.getText(), "chỉ số nước mới");
                    BigDecimal eRep = replaceChk.isSelected() ? ValidationUtil.parseDecimal(eRepF.getText(), "điện công tơ cũ") : BigDecimal.ZERO;
                    BigDecimal wRep = replaceChk.isSelected() ? ValidationUtil.parseDecimal(wRepF.getText(), "nước đồng hồ cũ") : BigDecimal.ZERO;
                    BigDecimal eReset = replaceChk.isSelected() && !ValidationUtil.isBlank(eResetF.getText())
                            ? ValidationUtil.parseDecimal(eResetF.getText(), "chỉ số đầu công tơ điện mới") : null;
                    BigDecimal wReset = replaceChk.isSelected() && !ValidationUtil.isBlank(wResetF.getText())
                            ? ValidationUtil.parseDecimal(wResetF.getText(), "chỉ số đầu đồng hồ nước mới") : null;

                    // Validate som phia giao dien (T03)
                    BigDecimal eBase = eReset != null ? eReset : prevVals[0];
                    BigDecimal wBase = wReset != null ? wReset : prevVals[1];
                    String errE = ValidationUtil.validateMeterReading(eBase, eNew, "điện");
                    if (errE != null) throw new IllegalArgumentException(errE);
                    String errW = ValidationUtil.validateMeterReading(wBase, wNew, "nước");
                    if (errW != null) throw new IllegalArgumentException(errW);

                    MeterReadingDTO saved = gateway.recordMeterReading(session, new MeterReadingRequest(
                            sel.id(), y, m, eNew, wNew, noteF.getText().trim(), eRep, wRep, eReset, wReset, isEdit));
                    DialogUtil.success(d, "Đã lưu chỉ số phòng " + saved.roomCode()
                            + ".\nĐiện tiêu thụ: " + FormatUtil.number(saved.elecUsage())
                            + " kWh | Nước tiêu thụ: " + FormatUtil.number(saved.waterUsage()) + " m³");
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
