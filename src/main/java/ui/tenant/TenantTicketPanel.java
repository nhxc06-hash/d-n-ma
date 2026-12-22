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
 * Cong khach thue (A04 / UC13 / T11): Gui yeu cau sua chua & huy khi phieu dang PENDING.
 */
public class TenantTicketPanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private List<MaintenanceTicketDTO> cache = new ArrayList<>();

    private final DefaultTableModel model = new DefaultTableModel(
            new String[]{"Mã phiếu", "Phòng", "Loại", "Tiêu đề", "Ngày gửi", "Người xử lý", "Chi phí", "Trạng thái"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };
    private final JTable table = new JTable(model);

    public TenantTicketPanel(BackendGateway gateway, SessionContext session) {
        this.gateway = gateway;
        this.session = session;
        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Yêu cầu sửa chữa của tôi",
                "UC13 • Chỉ được hủy khi phiếu đang Chờ tiếp nhận (PENDING) – kiểm thử T11");
        JButton cancelBtn = AppTheme.dangerButton("Hủy phiếu đã chọn", AppIcons.Name.CLOSE);
        JButton createBtn = AppTheme.primaryButton("Gửi yêu cầu mới", AppIcons.Name.PLUS);
        cancelBtn.addActionListener(e -> cancelSelected());
        createBtn.addActionListener(e -> openCreateDialog());
        hdr.addAction(cancelBtn).addAction(createBtn);

        AppTheme.styleTable(table);
        table.getColumnModel().getColumn(6).setCellRenderer(new CurrencyCellRenderer());
        table.getColumnModel().getColumn(7).setCellRenderer(new BadgeCellRenderer());

        JPanel card = AppTheme.cardPanel(new BorderLayout());
        card.add(new JScrollPane(table), BorderLayout.CENTER);
        add(hdr, BorderLayout.NORTH);
        add(card, BorderLayout.CENTER);
    }

    public void refresh() {
        try {
            cache = gateway.getMyTickets(session);
            model.setRowCount(0);
            for (MaintenanceTicketDTO t : cache) {
                model.addRow(new Object[]{t.ticketNo(), t.roomCode(), t.category(), t.title(),
                        FormatUtil.dateTime(t.reportedAt()),
                        t.handledByName() == null ? "Chưa tiếp nhận" : t.handledByName(),
                        t.repairCost(), FormatUtil.ticketStatusLabel(t.status())});
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void cancelSelected() {
        int r = table.getSelectedRow();
        if (r < 0) { DialogUtil.warning(this, "Vui lòng chọn phiếu cần hủy."); return; }
        MaintenanceTicketDTO t = cache.get(table.convertRowIndexToModel(r));
        if (!DialogUtil.confirm(this, "Hủy phiếu sự cố", "Bạn chắc chắn muốn hủy phiếu " + t.ticketNo() + "?")) return;
        try {
            gateway.cancelTenantTicket(session, t.id());
            DialogUtil.success(this, "Đã hủy phiếu " + t.ticketNo() + ".");
            refresh();
        } catch (ServiceException ex) {
            DialogUtil.error(this, ex);
        }
    }

    private void openCreateDialog() {
        if (session.getActiveContractId() == null) {
            DialogUtil.warning(this, "Bạn hiện không có hợp đồng ACTIVE để gửi yêu cầu sửa chữa.");
            return;
        }
        JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this), "Gửi yêu cầu báo sự cố mới", Dialog.ModalityType.APPLICATION_MODAL);
        d.setSize(450, 320);
        d.setLocationRelativeTo(this);
        JComboBox<String> catCb = new JComboBox<>(new String[]{"Điện", "Nước", "Điều hòa", "Cửa / Khóa", "Internet", "Khác"});
        JTextField titleF = new JTextField();
        JTextArea descA = new JTextArea(4, 20);

        JPanel form = new JPanel(new BorderLayout(0, 8));
        form.setBorder(BorderFactory.createEmptyBorder(16, 20, 8, 20));
        JPanel top = new JPanel(new GridLayout(0, 2, 8, 8));
        top.add(new JLabel("Loại sự cố:")); top.add(catCb);
        top.add(new JLabel("Tiêu đề ngắn gọn:")); top.add(titleF);
        form.add(top, BorderLayout.NORTH);
        form.add(new JScrollPane(descA), BorderLayout.CENTER);

        JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 10));
        JButton cancel = AppTheme.secondaryButton("Hủy", null);
        JButton send = AppTheme.primaryButton("Gửi yêu cầu", AppIcons.Name.CHECK);
        cancel.addActionListener(e -> d.dispose());
        send.addActionListener(e -> {
            if (ValidationUtil.isBlank(titleF.getText())) {
                DialogUtil.warning(d, "Vui lòng nhập tiêu đề sự cố.");
                return;
            }
            try {
                MaintenanceTicketDTO tk = gateway.createTenantTicket(session, session.getActiveContractId(),
                        (String) catCb.getSelectedItem(), titleF.getText().trim(), descA.getText().trim());
                DialogUtil.success(d, "Đã gửi phiếu sự cố " + tk.ticketNo() + " (Trạng thái: Chờ tiếp nhận).");
                d.dispose();
                refresh();
            } catch (ServiceException ex) {
                DialogUtil.error(d, ex);
            }
        });
        btns.add(cancel); btns.add(send);
        d.setLayout(new BorderLayout());
        d.add(form, BorderLayout.CENTER);
        d.add(btns, BorderLayout.SOUTH);
        d.setVisible(true);
    }
}
