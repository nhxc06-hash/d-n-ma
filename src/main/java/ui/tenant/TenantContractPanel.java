package ui.tenant;

import ui.components.*;
import ui.contract.BackendGateway;
import ui.contract.Models.*;
import ui.contract.ServiceException;
import ui.contract.SessionContext;
import ui.theme.AppColors;
import ui.theme.AppFonts;
import ui.theme.AppTheme;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.util.List;

/**
 * Cong khach thue (A04 / UC12): Xem hop dong ca nhan, tien coc, nguoi o ghep va dich vu.
 */
public class TenantContractPanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private final JPanel container = new JPanel(new BorderLayout(0, 14));

    public TenantContractPanel(BackendGateway gateway, SessionContext session) {
        this.gateway = gateway;
        this.session = session;
        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Hợp đồng thuê của tôi",
                "UC12 • Bạn chỉ xem được thông tin phòng, hợp đồng và tiền cọc của chính mình (BR01 / T10)");
        container.setOpaque(false);
        add(hdr, BorderLayout.NORTH);
        add(container, BorderLayout.CENTER);
    }

    public void refresh() {
        container.removeAll();
        try {
            List<ContractDTO> list = gateway.getMyContracts(session);
            if (list.isEmpty()) {
                container.add(new EmptyStatePanel("Chưa có hợp đồng thuê", "Vui lòng liên hệ quản lý cơ sở để biết thêm chi tiết."), BorderLayout.CENTER);
            } else {
                ContractDTO c = list.get(0);
                JPanel infoCard = AppTheme.cardPanel(new GridLayout(0, 2, 16, 10));
                addPair(infoCard, "Số hợp đồng", c.contractNo());
                addPair(infoCard, "Trạng thái", FormatUtil.contractStatusLabel(c.status()));
                addPair(infoCard, "Cơ sở & Phòng", c.branchName() + " – Phòng " + c.roomCode());
                addPair(infoCard, "Thời hạn hợp đồng", FormatUtil.date(c.startDate()) + " → " + FormatUtil.date(c.endDate()));
                addPair(infoCard, "Giá thuê thỏa thuận", FormatUtil.vnd(c.agreedRent()) + "/tháng");
                addPair(infoCard, "Tiền cọc đang giữ", FormatUtil.vnd(c.depositAmount()));
                addPair(infoCard, "Chỉ số điện ban đầu", FormatUtil.number(c.initialElectric()) + " kWh");
                addPair(infoCard, "Chỉ số nước ban đầu", FormatUtil.number(c.initialWater()) + " m³");

                DefaultTableModel mm = new DefaultTableModel(new String[]{"Người ở ghép", "CCCD", "SĐT", "Ngày vào"}, 0) {
                    @Override public boolean isCellEditable(int r, int col) { return false; }
                };
                for (ContractMemberDTO m : c.members()) {
                    mm.addRow(new Object[]{m.fullName(), m.citizenId(), m.phone(), FormatUtil.date(m.joinedAt())});
                }
                JTable mt = new JTable(mm); AppTheme.styleTable(mt);
                JPanel memCard = AppTheme.cardPanel(new BorderLayout(0, 8));
                JLabel ml = new JLabel("Thành viên ở ghép (" + c.members().size() + ")");
                ml.setFont(AppFonts.SECTION_TITLE);
                memCard.add(ml, BorderLayout.NORTH);
                memCard.add(new JScrollPane(mt), BorderLayout.CENTER);

                DefaultTableModel sm = new DefaultTableModel(new String[]{"Dịch vụ đăng ký", "SL", "Đơn giá", "Đơn vị"}, 0) {
                    @Override public boolean isCellEditable(int r, int col) { return false; }
                };
                for (ContractServiceDTO s : c.services()) {
                    sm.addRow(new Object[]{s.serviceName(), s.quantity(), s.unitPrice(), s.unit()});
                }
                JTable st = new JTable(sm); AppTheme.styleTable(st);
                st.getColumnModel().getColumn(2).setCellRenderer(new CurrencyCellRenderer());
                JPanel svcCard = AppTheme.cardPanel(new BorderLayout(0, 8));
                JLabel sl = new JLabel("Dịch vụ cố định đang sử dụng");
                sl.setFont(AppFonts.SECTION_TITLE);
                svcCard.add(sl, BorderLayout.NORTH);
                svcCard.add(new JScrollPane(st), BorderLayout.CENTER);

                JPanel bottom = new JPanel(new GridLayout(1, 2, 14, 0));
                bottom.setOpaque(false);
                bottom.add(memCard);
                bottom.add(svcCard);

                container.add(infoCard, BorderLayout.NORTH);
                container.add(bottom, BorderLayout.CENTER);
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
        container.revalidate();
        container.repaint();
    }

    private void addPair(JPanel p, String k, String v) {
        JPanel cell = new JPanel(new GridLayout(2, 1, 0, 2));
        cell.setOpaque(false);
        JLabel kl = new JLabel(k);
        kl.setFont(AppFonts.SMALL);
        kl.setForeground(AppColors.textSecondary());
        JLabel vl = new JLabel(v);
        vl.setFont(AppFonts.SECTION_TITLE);
        vl.setForeground(AppColors.textPrimary());
        cell.add(kl);
        cell.add(vl);
        p.add(cell);
    }
}
