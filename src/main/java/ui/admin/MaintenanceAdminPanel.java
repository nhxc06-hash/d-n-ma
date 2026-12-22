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
import java.util.ArrayList;
import java.util.List;
import java.util.function.Supplier;

/**
 * F08 / UC14: Tiep nhan, tu tao va hoan tat phieu su co (chi phi, ben chiu phi, cach thu).
 */
public class MaintenanceAdminPanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private final Supplier<Long> branchSupplier;
    private List<MaintenanceTicketDTO> cache = new ArrayList<>();

    private final JComboBox<String> statusCb = new JComboBox<>(new String[]{"Tất cả", "Chờ tiếp nhận", "Đang xử lý", "Hoàn tất", "Đã hủy"});
    private final DefaultTableModel model = new DefaultTableModel(
            new String[]{"Mã phiếu", "Cơ sở", "Phòng", "Nguồn", "Loại", "Tiêu đề", "Người xử lý", "Chi phí", "Chịu phí", "Trạng thái"}, 0) {
        @Override public boolean isCellEditable(int r, int c) { return false; }
    };
    private final JTable table = new JTable(model);

    public MaintenanceAdminPanel(BackendGateway gateway, SessionContext session, Supplier<Long> branchSupplier) {
        this.gateway = gateway;
        this.session = session;
        this.branchSupplier = branchSupplier;

        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Tiếp nhận & xử lý sự cố bảo trì",
                "UC14 • Quy trình: PENDING → IN_PROGRESS → RESOLVED (thu phí 1 lần qua Hóa đơn hoặc Trừ cọc)");
        if (session.isManager() || session.isStaff()) {
            JButton createBtn = AppTheme.secondaryButton("Tạo phiếu mới", AppIcons.Name.PLUS);
            JButton acceptBtn = AppTheme.primaryButton("Tiếp nhận xử lý", AppIcons.Name.CHECK);
            JButton resolveBtn = AppTheme.successButton("Hoàn tất & ghi chi phí", AppIcons.Name.WRENCH);
            createBtn.addActionListener(e -> openCreateDialog());
            acceptBtn.addActionListener(e -> acceptSelected());
            resolveBtn.addActionListener(e -> openResolveDialog());
            hdr.addAction(createBtn).addAction(acceptBtn).addAction(resolveBtn);
        }

        JPanel toolbar = AppTheme.cardPanel(new FlowLayout(FlowLayout.LEFT, 10, 0));
        toolbar.add(new JLabel("Trạng thái:")); toolbar.add(statusCb);
        statusCb.addActionListener(e -> refresh());

        AppTheme.styleTable(table);
        table.getColumnModel().getColumn(7).setCellRenderer(new CurrencyCellRenderer());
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

    private MaintenanceTicketDTO selected() {
        int r = table.getSelectedRow();
        if (r < 0) { DialogUtil.warning(this, "Vui lòng chọn một phiếu sự cố."); return null; }
        return cache.get(table.convertRowIndexToModel(r));
    }

    public void refresh() {
        TicketStatus st = switch (statusCb.getSelectedIndex()) {
            case 1 -> TicketStatus.PENDING;
            case 2 -> TicketStatus.IN_PROGRESS;
            case 3 -> TicketStatus.RESOLVED;
            case 4 -> TicketStatus.CANCELLED;
            default -> null;
        };
        try {
            cache = gateway.getTickets(session, branchSupplier.get(), st);
            model.setRowCount(0);
            for (MaintenanceTicketDTO t : cache) {
                model.addRow(new Object[]{
                        t.ticketNo(), t.branchName(), t.roomCode(),
                        t.reportedByType() == ReportedByType.TENANT ? "Khách báo" : "Nhân viên",
                        t.category(), t.title(),
                        t.handledByName() == null ? "—" : t.handledByName(),
                        t.repairCost(),
                        t.payerType() == PayerType.TENANT
                                ? ("Khách (" + (t.chargeMethod() == null ? "—" : t.chargeMethod().name()) + ")")
                                : "Chủ trọ",
                        FormatUtil.ticketStatusLabel(t.status())
                });
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void acceptSelected() {
        MaintenanceTicketDTO t = selected();
        if (t == null) return;
        try {
            gateway.processTicket(session, new TicketProcessRequest("ACCEPT", t.id(), null, null, null, null,
                    BigDecimal.ZERO, PayerType.OWNER, null, session.getUserId()));
            DialogUtil.success(this, "Đã tiếp nhận phiếu " + t.ticketNo() + ". Khách thuê không thể hủy phiếu này nữa (T11).");
            refresh();
        } catch (ServiceException ex) {
            DialogUtil.error(this, ex);
        }
    }

    private void openCreateDialog() {
        try {
            List<RoomDTO> rooms = gateway.getRooms(session, branchSupplier.get());
            JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this), "Nhân viên tự tạo phiếu sự cố", Dialog.ModalityType.APPLICATION_MODAL);
            d.setSize(450, 340);
            d.setLocationRelativeTo(this);
            JComboBox<RoomDTO> rCb = new JComboBox<>(rooms.toArray(new RoomDTO[0]));
            JComboBox<String> catCb = new JComboBox<>(new String[]{"Điện", "Nước", "Điều hòa", "Cửa / Khóa", "Nội thất", "Khác"});
            JTextField titleF = new JTextField();
            JTextArea descA = new JTextArea(3, 20);

            JPanel form = new JPanel(new BorderLayout(0, 8));
            form.setBorder(BorderFactory.createEmptyBorder(16, 20, 8, 20));
            JPanel top = new JPanel(new GridLayout(0, 2, 8, 8));
            top.add(new JLabel("Phòng:")); top.add(rCb);
            top.add(new JLabel("Loại sự cố:")); top.add(catCb);
            top.add(new JLabel("Tiêu đề:")); top.add(titleF);
            form.add(top, BorderLayout.NORTH);
            form.add(new JScrollPane(descA), BorderLayout.CENTER);

            JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 10));
            JButton cancel = AppTheme.secondaryButton("Hủy", null);
            JButton save = AppTheme.primaryButton("Tạo phiếu", AppIcons.Name.CHECK);
            cancel.addActionListener(e -> d.dispose());
            save.addActionListener(e -> {
                try {
                    RoomDTO r = (RoomDTO) rCb.getSelectedItem();
                    gateway.processTicket(session, new TicketProcessRequest("CREATE", null, r.id(),
                            (String) catCb.getSelectedItem(), titleF.getText().trim(), descA.getText().trim(),
                            BigDecimal.ZERO, PayerType.OWNER, null, null));
                    DialogUtil.success(d, "Đã tạo phiếu sự cố ở trạng thái PENDING.");
                    d.dispose();
                    refresh();
                } catch (ServiceException ex) {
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

    private void openResolveDialog() {
        MaintenanceTicketDTO t = selected();
        if (t == null) return;
        if (t.status() != TicketStatus.IN_PROGRESS) {
            DialogUtil.warning(this, "Chỉ hoàn tất phiếu đang xử lý (IN_PROGRESS).");
            return;
        }
        JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this), "Hoàn tất phiếu " + t.ticketNo(), Dialog.ModalityType.APPLICATION_MODAL);
        d.setSize(430, 310);
        d.setLocationRelativeTo(this);
        JTextField costF = new JTextField("0");
        JComboBox<PayerType> payerCb = new JComboBox<>(PayerType.values());
        JComboBox<ChargeMethod> methodCb = new JComboBox<>(ChargeMethod.values());
        methodCb.setEnabled(false);
        payerCb.addActionListener(e -> methodCb.setEnabled(payerCb.getSelectedItem() == PayerType.TENANT));

        JPanel form = new JPanel(new GridLayout(0, 2, 10, 8));
        form.setBorder(BorderFactory.createEmptyBorder(18, 22, 10, 22));
        form.add(new JLabel("Chi phí sửa chữa (VNĐ):")); form.add(costF);
        form.add(new JLabel("Bên chịu phí:")); form.add(payerCb);
        form.add(new JLabel("Cách thu (nếu khách chịu):")); form.add(methodCb);

        JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 12));
        JButton cancel = AppTheme.secondaryButton("Hủy", null);
        JButton save = AppTheme.successButton("Hoàn tất phiếu", AppIcons.Name.CHECK);
        cancel.addActionListener(e -> d.dispose());
        save.addActionListener(e -> {
            try {
                BigDecimal cost = ValidationUtil.parseMoney(costF.getText());
                PayerType pt = (PayerType) payerCb.getSelectedItem();
                ChargeMethod cm = (pt == PayerType.TENANT && cost.signum() > 0) ? (ChargeMethod) methodCb.getSelectedItem() : null;
                gateway.processTicket(session, new TicketProcessRequest("RESOLVE", t.id(), null, null, null, null,
                        cost, pt, cm, null));
                DialogUtil.success(d, "Đã hoàn tất phiếu sự cố " + t.ticketNo() + ".");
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
