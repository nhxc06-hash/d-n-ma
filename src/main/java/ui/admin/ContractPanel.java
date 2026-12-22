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
import java.util.ArrayList;
import java.util.List;
import java.util.function.Supplier;

/**
 * F05 / UC07-UC08: Danh sach hop dong, lap hop dong moi va thanh ly quyet toan coc.
 */
public class ContractPanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private final Supplier<Long> branchSupplier;
    private List<ContractDTO> cache = new ArrayList<>();

    private final JComboBox<String> statusCb = new JComboBox<>(new String[]{"Tất cả", "Đang hiệu lực (ACTIVE)", "Đã thanh lý (TERMINATED)"});
    private final DefaultTableModel model = new DefaultTableModel(
            new String[]{"Số HĐ", "Cơ sở", "Phòng", "Khách đại diện", "Ngày bắt đầu", "Ngày kết thúc", "Giá thuê", "Tiền cọc", "Hoàn cọc", "Trạng thái"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };
    private final JTable table = new JTable(model);

    public ContractPanel(BackendGateway gateway, SessionContext session, Supplier<Long> branchSupplier) {
        this.gateway = gateway;
        this.session = session;
        this.branchSupplier = branchSupplier;

        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Hợp đồng thuê phòng & thanh lý",
                "UC07–UC08 • Tối đa 01 hợp đồng ACTIVE / phòng và / khách đại diện (T01, T02, T08)");
        JButton detailBtn = AppTheme.secondaryButton("Xem chi tiết", AppIcons.Name.FILE);
        detailBtn.addActionListener(e -> {
            ContractDTO c = selected();
            if (c != null) showDetail(c);
        });
        hdr.addAction(detailBtn);
        if (session.isManager()) {
            JButton termBtn = AppTheme.dangerButton("Thanh lý hợp đồng", AppIcons.Name.CLOSE);
            JButton createBtn = AppTheme.primaryButton("Lập hợp đồng mới", AppIcons.Name.PLUS);
            termBtn.addActionListener(e -> {
                ContractDTO c = selected();
                if (c == null) return;
                if (c.status() != ContractStatus.ACTIVE) {
                    DialogUtil.warning(this, "Chỉ thanh lý hợp đồng đang ở trạng thái ACTIVE.");
                    return;
                }
                new TerminateContractDialog(SwingUtilities.getWindowAncestor(this), gateway, session, c, this::refresh).setVisible(true);
            });
            createBtn.addActionListener(e ->
                    new CreateContractDialog(SwingUtilities.getWindowAncestor(this), gateway, session, branchSupplier.get(), this::refresh).setVisible(true));
            hdr.addAction(termBtn).addAction(createBtn);
        }

        JPanel toolbar = AppTheme.cardPanel(new FlowLayout(FlowLayout.LEFT, 10, 0));
        toolbar.add(new JLabel("Trạng thái:"));
        toolbar.add(statusCb);
        statusCb.addActionListener(e -> refresh());

        AppTheme.styleTable(table);
        CurrencyCellRenderer money = new CurrencyCellRenderer();
        table.getColumnModel().getColumn(6).setCellRenderer(money);
        table.getColumnModel().getColumn(7).setCellRenderer(money);
        table.getColumnModel().getColumn(8).setCellRenderer(money);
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

    private ContractDTO selected() {
        int r = table.getSelectedRow();
        if (r < 0) { DialogUtil.warning(this, "Vui lòng chọn một hợp đồng trong bảng."); return null; }
        return cache.get(table.convertRowIndexToModel(r));
    }

    public void refresh() {
        int idx = statusCb.getSelectedIndex();
        ContractStatus st = idx == 1 ? ContractStatus.ACTIVE : (idx == 2 ? ContractStatus.TERMINATED : null);
        try {
            cache = gateway.getContracts(session, branchSupplier.get(), st);
            model.setRowCount(0);
            for (ContractDTO c : cache) {
                model.addRow(new Object[]{
                        c.contractNo(), c.branchName(), c.roomCode(), c.tenantName(),
                        FormatUtil.date(c.startDate()), FormatUtil.date(c.endDate()),
                        c.agreedRent(), c.depositAmount(),
                        c.refundAmount() == null ? "—" : c.refundAmount(),
                        FormatUtil.contractStatusLabel(c.status())
                });
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void showDetail(ContractDTO c) {
        StringBuilder sb = new StringBuilder();
        sb.append("Số hợp đồng: ").append(c.contractNo()).append("\n");
        sb.append("Cơ sở / Phòng: ").append(c.branchName()).append(" – ").append(c.roomCode()).append("\n");
        sb.append("Khách đại diện: ").append(c.tenantName()).append(" (").append(c.tenantPhone()).append(")\n");
        sb.append("Thời hạn: ").append(FormatUtil.date(c.startDate())).append(" → ").append(FormatUtil.date(c.endDate())).append("\n");
        sb.append("Giá thuê thỏa thuận: ").append(FormatUtil.vnd(c.agreedRent())).append("/tháng\n");
        sb.append("Chỉ số đầu kỳ: Điện ").append(FormatUtil.number(c.initialElectric()))
                .append(" kWh | Nước ").append(FormatUtil.number(c.initialWater())).append(" m³\n");
        sb.append("Tiền cọc: ").append(FormatUtil.vnd(c.depositAmount())).append("\n");
        if (c.status() == ContractStatus.TERMINATED) {
            sb.append("Khấu trừ: ").append(FormatUtil.vnd(c.depositDeduction()))
                    .append(" | Hoàn trả: ").append(FormatUtil.vnd(c.refundAmount())).append("\n");
            sb.append("Lý do khấu trừ: ").append(c.deductionReason() == null ? "Không có" : c.deductionReason()).append("\n");
        }
        sb.append("\nNgười ở ghép (").append(c.members().size()).append("):\n");
        for (ContractMemberDTO m : c.members()) {
            sb.append("  • ").append(m.fullName()).append(" (CCCD: ").append(m.citizenId()).append(")\n");
        }
        sb.append("\nDịch vụ đăng ký (").append(c.services().size()).append("):\n");
        for (ContractServiceDTO s : c.services()) {
            sb.append("  • ").append(s.serviceName()).append(" × ").append(s.quantity())
                    .append(" = ").append(FormatUtil.vnd(s.unitPrice())).append("/").append(s.unit()).append("\n");
        }
        DialogUtil.info(this, "Chi tiết hợp đồng " + c.contractNo(), sb.toString());
    }
}
