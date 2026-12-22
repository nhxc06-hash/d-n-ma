package ui.tenant;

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
import java.util.ArrayList;
import java.util.List;

/**
 * Cong khach thue (A04 / UC12): Tra cuu chi so dien nuoc, hoa don va lich su thanh toan ca nhan.
 */
public class TenantInvoicePanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private List<InvoiceDTO> cache = new ArrayList<>();

    private final DefaultTableModel invModel = new DefaultTableModel(
            new String[]{"Mã hóa đơn", "Kỳ", "Phòng", "Tổng tiền", "Đã trả", "Còn nợ", "Hạn nộp", "Trạng thái"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };
    private final DefaultTableModel mrModel = new DefaultTableModel(
            new String[]{"Kỳ", "Phòng", "Điện cũ", "Điện mới", "Tiêu thụ điện (kWh)", "Nước cũ", "Nước mới", "Tiêu thụ nước (m³)"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };
    private final JTable invTable = new JTable(invModel);

    public TenantInvoicePanel(BackendGateway gateway, SessionContext session) {
        this.gateway = gateway;
        this.session = session;
        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Điện nước & hóa đơn cá nhân",
                "UC12 • Tra cứu chi tiết từng khoản thu và lịch sử nộp tiền (chỉ đọc – T10)");
        JButton detailBtn = AppTheme.primaryButton("Xem chi tiết hóa đơn", AppIcons.Name.FILE);
        detailBtn.addActionListener(e -> {
            int r = invTable.getSelectedRow();
            if (r < 0) { DialogUtil.warning(this, "Vui lòng chọn một hóa đơn."); return; }
            showDetail(cache.get(invTable.convertRowIndexToModel(r)));
        });
        hdr.addAction(detailBtn);

        AppTheme.styleTable(invTable);
        CurrencyCellRenderer money = new CurrencyCellRenderer();
        invTable.getColumnModel().getColumn(3).setCellRenderer(money);
        invTable.getColumnModel().getColumn(4).setCellRenderer(money);
        invTable.getColumnModel().getColumn(5).setCellRenderer(money);
        invTable.getColumnModel().getColumn(7).setCellRenderer(new BadgeCellRenderer());

        JTable mrTable = new JTable(mrModel);
        AppTheme.styleTable(mrTable);

        JTabbedPane tabs = new JTabbedPane();
        JPanel t1 = AppTheme.cardPanel(new BorderLayout()); t1.add(new JScrollPane(invTable), BorderLayout.CENTER);
        JPanel t2 = AppTheme.cardPanel(new BorderLayout()); t2.add(new JScrollPane(mrTable), BorderLayout.CENTER);
        tabs.addTab("Hóa đơn của tôi", t1);
        tabs.addTab("Lịch sử chỉ số điện / nước", t2);

        add(hdr, BorderLayout.NORTH);
        add(tabs, BorderLayout.CENTER);
    }

    public void refresh() {
        try {
            cache = gateway.getMyInvoices(session);
            invModel.setRowCount(0);
            for (InvoiceDTO i : cache) {
                invModel.addRow(new Object[]{i.invoiceNo(), FormatUtil.period(i.billingMonth(), i.billingYear()),
                        i.roomCode(), i.totalAmount(), i.paidAmount(), i.remainingDebt(),
                        FormatUtil.date(i.dueDate()), FormatUtil.invoiceStatusLabel(i.status())});
            }
            mrModel.setRowCount(0);
            for (MeterReadingDTO m : gateway.getMyMeterReadings(session)) {
                mrModel.addRow(new Object[]{FormatUtil.period(m.billingMonth(), m.billingYear()), m.roomCode(),
                        FormatUtil.number(m.elecOld()), FormatUtil.number(m.elecNew()), FormatUtil.number(m.elecUsage()),
                        FormatUtil.number(m.waterOld()), FormatUtil.number(m.waterNew()), FormatUtil.number(m.waterUsage())});
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void showDetail(InvoiceDTO i) {
        StringBuilder sb = new StringBuilder("Hóa đơn: " + i.invoiceNo() + " (Kỳ " + FormatUtil.period(i.billingMonth(), i.billingYear()) + ")\n\nChi tiết khoản thu:\n");
        for (InvoiceLineDTO l : i.lines()) {
            sb.append("  • ").append(FormatUtil.lineTypeLabel(l.lineType())).append(" – ")
                    .append(l.description()).append(": ").append(FormatUtil.vnd(l.lineAmount())).append("\n");
        }
        sb.append("\nTổng phải trả: ").append(FormatUtil.vnd(i.totalAmount()))
                .append("\nĐã thanh toán: ").append(FormatUtil.vnd(i.paidAmount()))
                .append("\nCòn lại: ").append(FormatUtil.vnd(i.remainingDebt()))
                .append("\n\nLịch sử nộp tiền (").append(i.payments().size()).append(" đợt):\n");
        for (PaymentDTO p : i.payments()) {
            sb.append("  • ").append(p.receiptNo()).append(" | ").append(FormatUtil.dateTime(p.paidAt()))
                    .append(" | ").append(FormatUtil.vnd(p.amount())).append(" (")
                    .append(FormatUtil.paymentMethodLabel(p.paymentMethod())).append(")\n");
        }
        DialogUtil.info(this, "Chi tiết hóa đơn " + i.invoiceNo(), sb.toString());
    }
}
