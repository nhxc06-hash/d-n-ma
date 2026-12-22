package ui.admin;

import ui.components.*;
import ui.contract.BackendGateway;
import ui.contract.Models.*;
import ui.contract.ServiceException;
import ui.contract.SessionContext;
import ui.theme.AppTheme;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.time.LocalDate;
import java.util.function.Supplier;

/**
 * F08 / UC15: Trung tam bao cao & thong ke (6 tab khop Views & truy van Q03, Q04, Q05, Q07, Q08, Q10).
 */
public class ReportPanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private final Supplier<Long> branchSupplier;
    private final JSpinner year = new JSpinner(new SpinnerNumberModel(LocalDate.now().getYear(),2020,2100,1));
    private final JSpinner month = new JSpinner(new SpinnerNumberModel(LocalDate.now().getMonthValue(),1,12,1));

    private final DefaultTableModel revModel = roModel("Cơ sở", "Tháng/Năm", "Doanh thu phát sinh", "Doanh thu thực thu");
    private final DefaultTableModel overdueModel = roModel("Cơ sở", "Phòng", "Khách thuê", "SĐT", "Mã HĐơn", "Tổng tiền", "Đã thu", "Còn nợ", "Hạn nộp", "Trễ (ngày)");
    private final DefaultTableModel depModel = roModel("Cơ sở", "Tổng HĐ", "HĐ hiệu lực", "Đã nhận cọc", "Đang giữ", "Đã khấu trừ", "Đã hoàn", "Chênh lệch");
    private final DefaultTableModel utilModel = roModel("Cơ sở", "Phòng", "Loại", "Mức tiêu thụ", "Đơn vị", "Hạng");
    private final DefaultTableModel maintModel = roModel("Loại sự cố", "Số phiếu", "Chủ trọ chịu", "Khách chịu", "Tổng chi phí");
    private final DefaultTableModel profitModel = roModel("Cơ sở", "Tháng/Năm", "Phát sinh", "Thực thu", "Chi phí sửa chữa", "Lợi nhuận gộp vận hành");

    public ReportPanel(BackendGateway gateway, SessionContext session, Supplier<Long> branchSupplier) {
        this.gateway = gateway;
        this.session = session;
        this.branchSupplier = branchSupplier;

        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Báo cáo thống kê & đối soát công nợ",
                "UC15 • Số liệu khớp Views & truy vấn Q03–Q10 (tiền cọc hạch toán riêng, không tính vào doanh thu)");

        JTabbedPane tabs = new JTabbedPane();
        tabs.addTab("Doanh thu (Q03)", wrapTable(revModel, 2, 3));
        tabs.addTab("Công nợ quá hạn (Q05)", wrapTable(overdueModel, 5, 6, 7));
        tabs.addTab("Đối soát tiền cọc (Q07)", wrapTable(depModel, 3, 4, 5, 6, 7));
        tabs.addTab("Top 10 điện/nước (Q04)", wrapTable(utilModel));
        tabs.addTab("Chi phí bảo trì (Q08)", wrapTable(maintModel, 2, 3, 4));
        tabs.addTab("Lợi nhuận gộp (Q10)", wrapTable(profitModel, 2, 3, 4, 5));

        JPanel controls = new JPanel(new FlowLayout(FlowLayout.LEFT));
        controls.setOpaque(false); controls.add(new JLabel("Năm")); controls.add(year); controls.add(new JLabel("Tháng")); controls.add(month);
        JButton load = new JButton("Xem báo cáo"); load.addActionListener(e -> refresh()); controls.add(load);
        JPanel top = new JPanel(new BorderLayout()); top.setOpaque(false); top.add(hdr,BorderLayout.NORTH); top.add(controls,BorderLayout.SOUTH);
        add(top, BorderLayout.NORTH);
        add(tabs, BorderLayout.CENTER);
    }

    private DefaultTableModel roModel(String... cols) {
        return new DefaultTableModel(cols, 0) {
            @Override public boolean isCellEditable(int r, int c) { return false; }
        };
    }

    private JPanel wrapTable(DefaultTableModel m, int... moneyCols) {
        JTable t = new JTable(m);
        AppTheme.styleTable(t);
        CurrencyCellRenderer cr = new CurrencyCellRenderer();
        for (int c : moneyCols) t.getColumnModel().getColumn(c).setCellRenderer(cr);
        JPanel card = AppTheme.cardPanel(new BorderLayout());
        card.add(new JScrollPane(t), BorderLayout.CENTER);
        return card;
    }

    public void refresh() {
        Long bid = branchSupplier.get();
        int y = (int) year.getValue(), m = (int) month.getValue();
        try {
            revModel.setRowCount(0);
            for (RevenueReportRow r : gateway.getRevenueReport(session, bid, y)) {
                revModel.addRow(new Object[]{r.branchName(), FormatUtil.period(r.month(), r.year()),
                        r.totalBilled(), r.totalCollected()});
            }

            overdueModel.setRowCount(0);
            for (OverdueReportRow o : gateway.getOverdueInvoices(session, bid)) {
                overdueModel.addRow(new Object[]{o.branchName(), o.roomCode(), o.tenantName(), o.tenantPhone(),
                        o.invoiceNo(), o.totalAmount(), o.paidAmount(), o.remainingDebt(),
                        FormatUtil.date(o.dueDate()), o.overdueDays()});
            }

            depModel.setRowCount(0);
            for (DepositReportRow d : gateway.getDepositSummary(session, bid)) {
                depModel.addRow(new Object[]{d.branchName(), d.totalContracts(), d.activeContracts(),
                        d.totalReceived(), d.totalHeld(), d.totalDeducted(), d.totalRefunded(), d.discrepancy()});
            }

            utilModel.setRowCount(0);
            for (UtilityTopRow u : gateway.getUtilityTop10(session, bid, y, m)) {
                utilModel.addRow(new Object[]{u.branchName(), u.roomCode(), u.utilityType(),
                        FormatUtil.number(u.usage()), u.unit(), "#" + u.rankInBranch()});
            }

            maintModel.setRowCount(0);
            for (MaintenanceCostRow mc : gateway.getMaintenanceCostReport(session, bid,
                    LocalDate.of(y, 1, 1), LocalDate.of(y, 12, 31))) {
                maintModel.addRow(new Object[]{mc.category(), mc.ticketCount(),
                        mc.ownerCost(), mc.tenantCost(), mc.totalCost()});
            }

            profitModel.setRowCount(0);
            for (ProfitReportRow p : gateway.getProfitReport(session, bid, y)) {
                profitModel.addRow(new Object[]{p.branchName(), FormatUtil.period(p.month(), p.year()),
                        p.billedAmount(), p.collectedAmount(), p.repairCost(), p.grossProfit()});
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }
}
