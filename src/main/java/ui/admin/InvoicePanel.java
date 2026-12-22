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
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.function.Supplier;

/**
 * F07 / UC10-UC11: Chot hoa don thang (tinh thang le), xem chi tiet, huy hoa don va thu tien nhieu dot.
 */
public class InvoicePanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private final Supplier<Long> branchSupplier;
    private List<InvoiceDTO> cache = new ArrayList<>();

    private final JComboBox<String> statusCb = new JComboBox<>(new String[]{"Tất cả trạng thái", "Chưa thu", "Thu 1 phần", "Đã thu đủ", "Đã hủy"});
    private final JComboBox<String> monthCb = new JComboBox<>(new String[]{"Tất cả tháng", "1","2","3","4","5","6","7","8","9","10","11","12"});
    private final JSpinner yearSp = new JSpinner(new SpinnerNumberModel(LocalDate.now().getYear(),2020,2100,1));
    private final DefaultTableModel model = new DefaultTableModel(
            new String[]{"Mã hóa đơn", "Kỳ", "Cơ sở", "Phòng", "Khách thuê", "Tổng tiền", "Đã thu", "Còn nợ", "Hạn nộp", "Trạng thái"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };
    private final JTable table = new JTable(model);

    public InvoicePanel(BackendGateway gateway, SessionContext session, Supplier<Long> branchSupplier) {
        this.gateway = gateway;
        this.session = session;
        this.branchSupplier = branchSupplier;

        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Hóa đơn tháng & thu tiền nhiều đợt",
                "UC10–UC11 • Chốt tự động theo đơn giá hiệu lực (T04–T07); tiền cọc không cộng vào hóa đơn");
        JButton detailBtn = AppTheme.secondaryButton("Chi tiết / Lịch sử thu", AppIcons.Name.FILE);
        detailBtn.addActionListener(e -> { InvoiceDTO i = selected(); if (i != null) showDetail(i); });
        hdr.addAction(detailBtn);

        if (session.isManager() || session.isStaff()) {
            JButton payBtn = AppTheme.successButton("Thu tiền", AppIcons.Name.MONEY);
            payBtn.addActionListener(e -> {
                InvoiceDTO i = selected();
                if (i == null) return;
                if (i.status() == InvoiceStatus.PAID || i.status() == InvoiceStatus.CANCELLED) {
                    DialogUtil.warning(this, "Hóa đơn đã thu đủ hoặc đã hủy.");
                    return;
                }
                new PaymentDialog(SwingUtilities.getWindowAncestor(this), gateway, session, i, this::refresh).setVisible(true);
            });
            hdr.addAction(payBtn);
        }
        if (session.isManager()) {
            JButton cancelBtn = AppTheme.dangerButton("Hủy hóa đơn", AppIcons.Name.CLOSE);
            JButton genBtn = AppTheme.primaryButton("Chốt hóa đơn mới", AppIcons.Name.PLUS);
            cancelBtn.addActionListener(e -> cancelSelected());
            genBtn.addActionListener(e -> openGenerateDialog());
            hdr.addAction(cancelBtn).addAction(genBtn);
        }

        JPanel toolbar = AppTheme.cardPanel(new FlowLayout(FlowLayout.LEFT, 10, 0));
        toolbar.add(new JLabel("Kỳ tháng:")); toolbar.add(monthCb);
        toolbar.add(new JLabel("Năm:")); toolbar.add(yearSp);
        yearSp.addChangeListener(e -> refresh());
        toolbar.add(new JLabel("Trạng thái:")); toolbar.add(statusCb);
        monthCb.addActionListener(e -> refresh());
        statusCb.addActionListener(e -> refresh());

        AppTheme.styleTable(table);
        CurrencyCellRenderer money = new CurrencyCellRenderer();
        table.getColumnModel().getColumn(5).setCellRenderer(money);
        table.getColumnModel().getColumn(6).setCellRenderer(money);
        table.getColumnModel().getColumn(7).setCellRenderer(money);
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

    private InvoiceDTO selected() {
        int r = table.getSelectedRow();
        if (r < 0) { DialogUtil.warning(this, "Vui lòng chọn một hóa đơn."); return null; }
        return cache.get(table.convertRowIndexToModel(r));
    }

    public void refresh() {
        int sIdx = statusCb.getSelectedIndex();
        InvoiceStatus st = switch (sIdx) {
            case 1 -> InvoiceStatus.UNPAID;
            case 2 -> InvoiceStatus.PARTIALLY_PAID;
            case 3 -> InvoiceStatus.PAID;
            case 4 -> InvoiceStatus.CANCELLED;
            default -> null;
        };
        Integer m = monthCb.getSelectedIndex() == 0 ? null : Integer.parseInt((String) monthCb.getSelectedItem());
        try {
            cache = gateway.getInvoices(session, branchSupplier.get(), (int) yearSp.getValue(), m, st);
            model.setRowCount(0);
            for (InvoiceDTO i : cache) {
                model.addRow(new Object[]{
                        i.invoiceNo(), FormatUtil.period(i.billingMonth(), i.billingYear()),
                        i.branchName(), i.roomCode(), i.tenantName(),
                        i.totalAmount(), i.paidAmount(), i.remainingDebt(),
                        FormatUtil.date(i.dueDate()), FormatUtil.invoiceStatusLabel(i.status())
                });
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void cancelSelected() {
        InvoiceDTO i = selected();
        if (i == null) return;
        String reason = JOptionPane.showInputDialog(this, "Nhập lý do hủy hóa đơn " + i.invoiceNo() + " (chỉ áp dụng khi chưa thu tiền):");
        if (reason == null) return;
        try {
            gateway.cancelInvoice(session, i.id(), reason.trim());
            DialogUtil.success(this, "Đã hủy hóa đơn " + i.invoiceNo() + " và gỡ liên kết phụ thu sự cố (nếu có).");
            refresh();
        } catch (ServiceException ex) {
            DialogUtil.error(this, ex);
        }
    }

    private void openGenerateDialog() {
        try {
            List<ContractDTO> active = gateway.getContracts(session, branchSupplier.get(), ContractStatus.ACTIVE);
            JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this), "Chốt & phát hành hóa đơn (UC10)", Dialog.ModalityType.APPLICATION_MODAL);
            d.setSize(480, 340);
            d.setLocationRelativeTo(this);
            JComboBox<ContractDTO> ctCb = new JComboBox<>(active.toArray(new ContractDTO[0]));
            var fmt = java.time.format.DateTimeFormatter.ofPattern("dd/MM/yyyy");
            LocalDate now = LocalDate.now();
            JTextField fromF = new JTextField(now.withDayOfMonth(1).format(fmt));
            JTextField toF = new JTextField(now.withDayOfMonth(now.lengthOfMonth()).format(fmt));
            Runnable setDates = () -> {
                ContractDTO selected = (ContractDTO) ctCb.getSelectedItem();
                LocalDate first = now.withDayOfMonth(1);
                if (selected != null && selected.startDate().isAfter(first)) first = selected.startDate();
                fromF.setText(first.format(fmt)); toF.setText(first.withDayOfMonth(first.lengthOfMonth()).format(fmt));
            };
            ctCb.addActionListener(e -> setDates.run()); setDates.run();
            JLabel previewLbl = new JLabel(" ");
            previewLbl.setFont(AppFonts.SMALL_BOLD);
            previewLbl.setForeground(AppColors.PRIMARY);

            Runnable updatePreview = () -> {
                try {
                    ContractDTO c = (ContractDTO) ctCb.getSelectedItem();
                    LocalDate f = ValidationUtil.parseDate(fromF.getText(), "Từ ngày");
                    LocalDate t = ValidationUtil.parseDate(toF.getText(), "Đến ngày");
                    if (c != null) {
                        previewLbl.setText("Tiền phòng tạm tính: " + FormatUtil.vnd(FormatUtil.calculateProratedRent(c.agreedRent(), f, t)));
                    }
                } catch (Exception e) {
                    previewLbl.setText("Kiểm tra định dạng ngày dd/MM/yyyy");
                }
            };
            ctCb.addActionListener(e -> updatePreview.run());
            updatePreview.run();

            JPanel form = new JPanel(new GridLayout(0, 2, 10, 8));
            form.setBorder(BorderFactory.createEmptyBorder(18, 22, 10, 22));
            form.add(new JLabel("Hợp đồng:")); form.add(ctCb);
            form.add(new JLabel("Từ ngày (dd/MM/yyyy):")); form.add(fromF);
            form.add(new JLabel("Đến ngày (dd/MM/yyyy):")); form.add(toF);
            form.add(new JLabel("Ước tính tiền phòng:")); form.add(previewLbl);

            JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 12));
            JButton prevBtn = AppTheme.secondaryButton("Xem tạm tính", null);
            prevBtn.addActionListener(e -> updatePreview.run());
            JButton cancel = AppTheme.secondaryButton("Hủy", null);
            JButton save = AppTheme.primaryButton("Chốt hóa đơn", AppIcons.Name.CHECK);
            cancel.addActionListener(e -> d.dispose());
            save.addActionListener(e -> {
                try {
                    ContractDTO c = (ContractDTO) ctCb.getSelectedItem();
                    LocalDate f = ValidationUtil.parseDate(fromF.getText(), "Từ ngày");
                    LocalDate t = ValidationUtil.parseDate(toF.getText(), "Đến ngày");
                    InvoiceDTO inv = gateway.generateMonthlyInvoice(session, c.id(), f, t);
                    DialogUtil.success(d, "Đã phát hành hóa đơn " + inv.invoiceNo()
                            + "\nTổng tiền: " + FormatUtil.vnd(inv.totalAmount())
                            + "\nHạn thanh toán: " + FormatUtil.date(inv.dueDate()));
                    d.dispose();
                    refresh();
                } catch (Exception ex) {
                    DialogUtil.error(d, ex);
                }
            });
            btns.add(prevBtn); btns.add(cancel); btns.add(save);
            d.setLayout(new BorderLayout());
            d.add(form, BorderLayout.CENTER);
            d.add(btns, BorderLayout.SOUTH);
            d.setVisible(true);
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void showDetail(InvoiceDTO i) {
        JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this),
                "Chi tiết hóa đơn " + i.invoiceNo(), Dialog.ModalityType.APPLICATION_MODAL);
        d.setSize(680, 500);
        d.setLocationRelativeTo(this);

        DefaultTableModel lm = new DefaultTableModel(new String[]{"#", "Loại", "Nội dung", "SL", "Đơn giá", "Thành tiền"}, 0);
        for (InvoiceLineDTO l : i.lines()) {
            lm.addRow(new Object[]{l.lineNo(), FormatUtil.lineTypeLabel(l.lineType()), l.description(), l.quantity(), l.unitPrice(), l.lineAmount()});
        }
        JTable lt = new JTable(lm);
        AppTheme.styleTable(lt);
        lt.getColumnModel().getColumn(4).setCellRenderer(new CurrencyCellRenderer());
        lt.getColumnModel().getColumn(5).setCellRenderer(new CurrencyCellRenderer());

        DefaultTableModel pm = new DefaultTableModel(new String[]{"Số phiếu thu", "Hình thức", "Thời điểm thu", "Người thu", "Số tiền", "Ghi chú"}, 0);
        for (PaymentDTO p : i.payments()) {
            pm.addRow(new Object[]{p.receiptNo(), FormatUtil.paymentMethodLabel(p.paymentMethod()),
                    FormatUtil.dateTime(p.paidAt()), p.receivedByName(), p.amount(), p.note() == null ? "—" : p.note()});
        }
        JTable pt = new JTable(pm);
        AppTheme.styleTable(pt);
        pt.getColumnModel().getColumn(4).setCellRenderer(new CurrencyCellRenderer());

        JLabel sum = new JLabel(String.format("Tổng hóa đơn: %s   |   Đã thu: %s   |   Còn nợ: %s   |   Trạng thái: %s",
                FormatUtil.vnd(i.totalAmount()), FormatUtil.vnd(i.paidAmount()),
                FormatUtil.vnd(i.remainingDebt()), FormatUtil.invoiceStatusLabel(i.status())));
        sum.setFont(AppFonts.BODY_BOLD);
        sum.setBorder(BorderFactory.createEmptyBorder(10, 14, 10, 14));

        JSplitPane split = new JSplitPane(JSplitPane.VERTICAL_SPLIT, new JScrollPane(lt), new JScrollPane(pt));
        split.setResizeWeight(0.6);

        d.setLayout(new BorderLayout());
        d.add(sum, BorderLayout.NORTH);
        d.add(split, BorderLayout.CENTER);
        d.setVisible(true);
    }
}
