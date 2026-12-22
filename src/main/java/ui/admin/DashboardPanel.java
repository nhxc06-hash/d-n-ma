package ui.admin;

import ui.components.*;
import ui.contract.BackendGateway;
import ui.contract.Models.*;
import ui.contract.ServiceException;
import ui.contract.SessionContext;
import ui.navigation.Route;
import ui.theme.AppColors;
import ui.theme.AppFonts;
import ui.theme.AppIcons;
import ui.theme.AppTheme;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.math.BigDecimal;
import java.util.List;
import java.util.function.Consumer;
import java.util.function.Supplier;

/**
 * Man hinh Tong quan (Dashboard) voi KPI Cards, ty le lap day theo co so,
 * hoa don qua han, su co dang mo va phim tat theo vai tro A01-A03.
 */
public class DashboardPanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private final Supplier<Long> branchSupplier;
    private final Consumer<Route> navigate;

    private final KpiCard kpiRooms = new KpiCard("Tổng số phòng", "0", "—", AppIcons.Name.ROOM, AppColors.PRIMARY);
    private final KpiCard kpiOccupancy = new KpiCard("Tỷ lệ lấp đầy", "0%", "—", AppIcons.Name.HOME, AppColors.SUCCESS);
    private final KpiCard kpiRevenue = new KpiCard("Phát sinh kỳ " + java.time.format.DateTimeFormatter.ofPattern("MM/yyyy").format(java.time.LocalDate.now()), "0 đ", "—", AppIcons.Name.MONEY, AppColors.INFO);
    private final KpiCard kpiDebt = new KpiCard("Công nợ quá hạn", "0 đ", "—", AppIcons.Name.ALERT, AppColors.DANGER);
    private final KpiCard kpiDeposit = new KpiCard("Quỹ cọc đang giữ", "0 đ", "Hạch toán riêng", AppIcons.Name.SHIELD, AppColors.PURPLE);
    private final KpiCard kpiTickets = new KpiCard("Sự cố đang mở", "0", "Chờ & đang xử lý", AppIcons.Name.WRENCH, AppColors.WARNING);

    private final JPanel occupancyBars = new JPanel();
    private final DefaultTableModel overdueModel = new DefaultTableModel(
            new String[]{"Cơ sở", "Phòng", "Khách thuê", "Mã HĐơn", "Còn nợ", "Trễ (ngày)", "Trạng thái"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };
    private final DefaultTableModel ticketModel = new DefaultTableModel(
            new String[]{"Mã phiếu", "Phòng", "Loại", "Tiêu đề", "Trạng thái"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };

    public DashboardPanel(BackendGateway gateway, SessionContext session,
                          Supplier<Long> branchSupplier, Consumer<Route> navigate) {
        this.gateway = gateway;
        this.session = session;
        this.branchSupplier = branchSupplier;
        this.navigate = navigate;

        setLayout(new BorderLayout(0, 14));
        setOpaque(false);

        SectionHeader header = new SectionHeader("Tổng quan vận hành",
                "Xin chào " + session.getFullName() + " • " + session.getRoleDisplay());
        if (session.isManager()) {
            JButton newContract = AppTheme.primaryButton("Lập hợp đồng", AppIcons.Name.PLUS);
            newContract.addActionListener(e -> navigate.accept(Route.CONTRACTS));
            header.addAction(newContract);
        }
        if (Route.METER_READINGS.isAllowedFor(session.getRole())) {
            JButton meterBtn = AppTheme.secondaryButton("Ghi điện nước", AppIcons.Name.BOLT);
            meterBtn.addActionListener(e -> navigate.accept(Route.METER_READINGS));
            header.addAction(meterBtn);
        }
        JButton roomBtn = AppTheme.secondaryButton("Sơ đồ phòng", AppIcons.Name.ROOM);
        roomBtn.addActionListener(e -> navigate.accept(Route.ROOMS));
        header.addAction(roomBtn);

        // KPI Grid 3x2
        JPanel kpiGrid = new JPanel(new GridLayout(2, 3, 14, 14));
        kpiGrid.setOpaque(false);
        kpiGrid.add(kpiRooms);
        kpiGrid.add(kpiOccupancy);
        kpiGrid.add(kpiRevenue);
        kpiGrid.add(kpiDebt);
        kpiGrid.add(kpiDeposit);
        kpiGrid.add(kpiTickets);

        // Middle & Bottom split
        JPanel bottom = new JPanel(new GridLayout(1, 2, 14, 0));
        bottom.setOpaque(false);

        // Left: Occupancy + Tickets
        JPanel leftCol = new JPanel(new BorderLayout(0, 14));
        leftCol.setOpaque(false);

        JPanel occCard = AppTheme.cardPanel(new BorderLayout(0, 10));
        JLabel occTitle = new JLabel("Tỷ lệ lấp đầy theo cơ sở");
        occTitle.setFont(AppFonts.SECTION_TITLE);
        occTitle.setForeground(AppColors.textPrimary());
        occupancyBars.setLayout(new BoxLayout(occupancyBars, BoxLayout.Y_AXIS));
        occupancyBars.setOpaque(false);
        occCard.add(occTitle, BorderLayout.NORTH);
        occCard.add(occupancyBars, BorderLayout.CENTER);

        JPanel tkCard = AppTheme.cardPanel(new BorderLayout(0, 10));
        JPanel tkHdr = new JPanel(new BorderLayout());
        tkHdr.setOpaque(false);
        JLabel tkTitle = new JLabel("Phiếu sự cố mới nhất");
        tkTitle.setFont(AppFonts.SECTION_TITLE);
        tkTitle.setForeground(AppColors.textPrimary());
        JButton tkMore = AppTheme.secondaryButton("Xem tất cả", null);
        tkMore.addActionListener(e -> navigate.accept(Route.MAINTENANCE));
        tkHdr.add(tkTitle, BorderLayout.WEST);
        tkHdr.add(tkMore, BorderLayout.EAST);
        JTable tkTable = new JTable(ticketModel);
        AppTheme.styleTable(tkTable);
        tkTable.getColumnModel().getColumn(4).setCellRenderer(new BadgeCellRenderer());
        tkCard.add(tkHdr, BorderLayout.NORTH);
        tkCard.add(new JScrollPane(tkTable), BorderLayout.CENTER);

        leftCol.add(occCard, BorderLayout.NORTH);
        leftCol.add(tkCard, BorderLayout.CENTER);

        // Right: Overdue Invoices
        JPanel debtCard = AppTheme.cardPanel(new BorderLayout(0, 10));
        JPanel dHdr = new JPanel(new BorderLayout());
        dHdr.setOpaque(false);
        JLabel dTitle = new JLabel("Hóa đơn quá hạn cần thu");
        dTitle.setFont(AppFonts.SECTION_TITLE);
        dTitle.setForeground(AppColors.textPrimary());
        JButton dMore = AppTheme.secondaryButton("Mở thu tiền", AppIcons.Name.INVOICE);
        dMore.addActionListener(e -> navigate.accept(Route.INVOICES));
        dHdr.add(dTitle, BorderLayout.WEST);
        dHdr.add(dMore, BorderLayout.EAST);

        JTable debtTable = new JTable(overdueModel);
        AppTheme.styleTable(debtTable);
        debtTable.getColumnModel().getColumn(4).setCellRenderer(new CurrencyCellRenderer());
        debtTable.getColumnModel().getColumn(6).setCellRenderer(new BadgeCellRenderer());
        debtCard.add(dHdr, BorderLayout.NORTH);
        debtCard.add(new JScrollPane(debtTable), BorderLayout.CENTER);

        bottom.add(leftCol);
        bottom.add(debtCard);

        JPanel body = new JPanel(new BorderLayout(0, 14));
        body.setOpaque(false);
        body.add(kpiGrid, BorderLayout.NORTH);
        body.add(bottom, BorderLayout.CENTER);

        add(header, BorderLayout.NORTH);
        add(body, BorderLayout.CENTER);
    }

    public void refresh() {
        Long bid = branchSupplier.get();
        try {
            DashboardSummaryDTO d = gateway.getDashboardSummary(session, bid);
            kpiRooms.setValue(String.valueOf(d.totalRooms()),
                    d.occupiedRooms() + " thuê • " + d.availableRooms() + " trống • " + d.maintenanceRooms() + " bảo trì");
            kpiOccupancy.setValue(String.format("%.1f%%", d.occupancyRate()),
                    d.totalBranches() + " cơ sở đang hiển thị");
            kpiRevenue.setValue(FormatUtil.vnd(d.monthlyBilled()),
                    "Đã thu: " + FormatUtil.vnd(d.monthlyCollected()));
            kpiDebt.setValue(FormatUtil.vnd(d.overdueDebt()),
                    d.overdueCount() + " hóa đơn quá hạn");
            kpiDeposit.setValue(FormatUtil.vnd(d.depositHeld()),
                    "Không tính vào doanh thu (BR10)");
            kpiTickets.setValue(String.valueOf(d.openTickets()),
                    "Phiếu chờ tiếp nhận / đang xử lý");

            occupancyBars.removeAll();
            for (BranchOccupancyDTO bo : d.branchOccupancies()) {
                JPanel row = new JPanel(new BorderLayout(8, 4));
                row.setOpaque(false);
                row.setBorder(BorderFactory.createEmptyBorder(4, 0, 6, 0));
                JLabel lbl = new JLabel(bo.branchName() + " (" + bo.occupiedRooms() + "/" + bo.totalRooms() + " phòng)");
                lbl.setFont(AppFonts.SMALL_BOLD);
                lbl.setForeground(AppColors.textPrimary());
                JLabel pct = new JLabel(String.format("%.1f%%", bo.occupancyRate()));
                pct.setFont(AppFonts.SMALL_BOLD);
                pct.setForeground(AppColors.PRIMARY);
                JPanel top = new JPanel(new BorderLayout());
                top.setOpaque(false);
                top.add(lbl, BorderLayout.WEST);
                top.add(pct, BorderLayout.EAST);

                JProgressBar bar = new JProgressBar(0, 100);
                bar.setValue((int) Math.round(bo.occupancyRate()));
                bar.setPreferredSize(new Dimension(0, 10));
                bar.setForeground(bo.occupancyRate() >= 80 ? AppColors.SUCCESS : AppColors.PRIMARY);
                row.add(top, BorderLayout.NORTH);
                row.add(bar, BorderLayout.CENTER);
                occupancyBars.add(row);
            }
            occupancyBars.revalidate();
            occupancyBars.repaint();

            // Overdue
            overdueModel.setRowCount(0);
            if (Route.REPORTS.isAllowedFor(session.getRole())) {
                List<OverdueReportRow> overdue = gateway.getOverdueInvoices(session, bid);
                for (OverdueReportRow o : overdue) {
                    overdueModel.addRow(new Object[]{
                            o.branchName(), o.roomCode(), o.tenantName(), o.invoiceNo(),
                            o.remainingDebt(), o.overdueDays(), FormatUtil.invoiceStatusLabel(o.status())
                    });
                }
            } else {
                List<InvoiceDTO> invs = gateway.getInvoices(session, bid, null, null, null);
                for (InvoiceDTO i : invs) {
                    if (i.status() == InvoiceStatus.UNPAID || i.status() == InvoiceStatus.PARTIALLY_PAID) {
                        overdueModel.addRow(new Object[]{
                                i.branchName(), i.roomCode(), i.tenantName(), i.invoiceNo(),
                                i.remainingDebt(), "—", FormatUtil.invoiceStatusLabel(i.status())
                        });
                    }
                }
            }

            // Recent tickets
            ticketModel.setRowCount(0);
            List<MaintenanceTicketDTO> tks = gateway.getTickets(session, bid, null);
            int limit = Math.min(8, tks.size());
            for (int i = 0; i < limit; i++) {
                MaintenanceTicketDTO t = tks.get(i);
                ticketModel.addRow(new Object[]{
                        t.ticketNo(), t.roomCode(), t.category(), t.title(), FormatUtil.ticketStatusLabel(t.status())
                });
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }
}
