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
import java.awt.*;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.*;
import java.util.List;

/**
 * Dialog Lap hop dong thue phong (UC07 / sp_CreateContract).
 * Kiem tra som: phong trong, khach chua co HD ACTIVE (T02), da co tai khoan Portal (50031), suc chua phong.
 */
public class CreateContractDialog extends JDialog {
    private final BackendGateway gateway;
    private final SessionContext session;
    private final Runnable onSuccess;

    private final JTextField contractNoF = new JTextField("HD" + (System.currentTimeMillis() % 100000));
    private final JComboBox<RoomDTO> roomCb = new JComboBox<>();
    private final JComboBox<TenantDTO> tenantCb = new JComboBox<>();
    private final JLabel tenantHintLbl = new JLabel(" ");
    private final JTextField startF = new JTextField(FormatUtil.date(LocalDate.now()));
    private final JTextField endF = new JTextField(FormatUtil.date(LocalDate.now().plusYears(1)));
    private final JTextField rentF = new JTextField();
    private final JTextField depositF = new JTextField();
    private final JTextField initElecF = new JTextField("0");
    private final JTextField initWaterF = new JTextField("0");
    private final Map<Long, JCheckBox> serviceChecks = new LinkedHashMap<>();
    private final Map<Long, JCheckBox> memberChecks = new LinkedHashMap<>();
    private final JLabel capacityHintLbl = new JLabel(" ");
    private final List<TenantDTO> allTenants = new ArrayList<>();

    public CreateContractDialog(Window owner, BackendGateway gateway, SessionContext session,
                                Long preferredBranchId, Runnable onSuccess) {
        super(owner, "Lập hợp đồng thuê phòng mới (UC07)", ModalityType.APPLICATION_MODAL);
        this.gateway = gateway;
        this.session = session;
        this.onSuccess = onSuccess;

        setSize(620, 720);
        setLocationRelativeTo(owner);

        JPanel form = new JPanel(new GridLayout(0, 2, 10, 8));
        form.setBorder(BorderFactory.createEmptyBorder(16, 22, 10, 22));
        form.add(new JLabel("Số hợp đồng:")); form.add(contractNoF);
        form.add(new JLabel("Chọn phòng trống:")); form.add(roomCb);
        form.add(new JLabel("Khách thuê đại diện:")); form.add(tenantCb);
        form.add(new JLabel("Kiểm tra hồ sơ khách:")); form.add(tenantHintLbl);
        form.add(new JLabel("Sức chứa phòng:")); form.add(capacityHintLbl);
        form.add(new JLabel("Ngày bắt đầu (dd/MM/yyyy):")); form.add(startF);
        form.add(new JLabel("Ngày kết thúc (dd/MM/yyyy):")); form.add(endF);
        form.add(new JLabel("Giá thuê thỏa thuận (VNĐ):")); form.add(rentF);
        form.add(new JLabel("Tiền cọc đã thu (VNĐ):")); form.add(depositF);
        form.add(new JLabel("Chỉ số điện ban đầu (kWh):")); form.add(initElecF);
        form.add(new JLabel("Chỉ số nước ban đầu (m³):")); form.add(initWaterF);

        JPanel memberPanel = new JPanel(new GridLayout(0, 1, 0, 3));
        memberPanel.setBorder(BorderFactory.createTitledBorder("Người ở ghép (tùy chọn – kiểm tra sức chứa tối đa phòng)"));

        JPanel svcPanel = new JPanel(new GridLayout(0, 1, 0, 4));
        svcPanel.setBorder(BorderFactory.createTitledBorder("Dịch vụ cố định đăng ký kèm"));

        try {
            List<RoomDTO> availRooms = gateway.getRooms(session, preferredBranchId).stream()
                    .filter(r -> r.status() == RoomStatus.AVAILABLE).toList();
            for (RoomDTO r : availRooms) roomCb.addItem(r);

            allTenants.addAll(gateway.getTenants(session, null, ""));
            for (TenantDTO t : allTenants) tenantCb.addItem(t);
            for (TenantDTO t : allTenants) {
                JCheckBox cb = new JCheckBox(t.fullName() + " (CCCD: " + t.citizenId() + ")");
                cb.addActionListener(e -> updateCapacityHint());
                memberChecks.put(t.id(), cb);
                memberPanel.add(cb);
            }

            for (ServiceDTO s : gateway.getServices(session)) {
                if (!s.active()) continue;
                JCheckBox cb = new JCheckBox(s.name() + " – " + FormatUtil.vnd(s.defaultPrice()) + "/" + s.unit(), true);
                serviceChecks.put(s.id(), cb);
                svcPanel.add(cb);
            }
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }

        roomCb.addActionListener(e -> { syncRoomRate(); updateCapacityHint(); });
        tenantCb.addActionListener(e -> { updateTenantHint(); updateCapacityHint(); });
        syncRoomRate();
        updateTenantHint();
        updateCapacityHint();

        JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 12));
        JButton cancel = AppTheme.secondaryButton("Hủy", null);
        JButton save = AppTheme.primaryButton("Xác nhận lập hợp đồng", AppIcons.Name.CHECK);
        cancel.addActionListener(e -> dispose());
        save.addActionListener(e -> submit());
        btns.add(cancel); btns.add(save);

        JPanel listsWrap = new JPanel(new GridLayout(1, 2, 10, 0));
        listsWrap.setBorder(BorderFactory.createEmptyBorder(0, 22, 10, 22));
        JScrollPane memScroll = new JScrollPane(memberPanel);
        memScroll.setPreferredSize(new Dimension(260, 180));
        JScrollPane svcScroll = new JScrollPane(svcPanel);
        svcScroll.setPreferredSize(new Dimension(260, 180));
        listsWrap.add(memScroll);
        listsWrap.add(svcScroll);

        JPanel body = new JPanel(new BorderLayout());
        body.add(form, BorderLayout.NORTH);
        body.add(listsWrap, BorderLayout.CENTER);
        setLayout(new BorderLayout());
        add(new JScrollPane(body), BorderLayout.CENTER);
        add(btns, BorderLayout.SOUTH);
    }

    private void updateCapacityHint() {
        RoomDTO r = (RoomDTO) roomCb.getSelectedItem();
        TenantDTO rep = (TenantDTO) tenantCb.getSelectedItem();
        long selectedMembers = memberChecks.entrySet().stream()
                .filter(en -> en.getValue().isSelected() && (rep == null || en.getKey() != rep.id()))
                .count();
        // Disable self-check for representative tenant
        for (var en : memberChecks.entrySet()) {
            boolean isRep = rep != null && en.getKey() == rep.id();
            if (isRep && en.getValue().isSelected()) en.getValue().setSelected(false);
            en.getValue().setEnabled(!isRep);
        }
        int totalPeople = 1 + (int) selectedMembers;
        capacityHintLbl.setFont(AppFonts.SMALL_BOLD);
        if (r == null) {
            capacityHintLbl.setText("—");
            capacityHintLbl.setForeground(AppColors.textMuted());
        } else if (totalPeople > r.maxOccupants()) {
            capacityHintLbl.setText("⚠ " + totalPeople + "/" + r.maxOccupants() + " người (VƯỢT SỨC CHỨA!)");
            capacityHintLbl.setForeground(AppColors.DANGER);
        } else {
            capacityHintLbl.setText("✓ " + totalPeople + "/" + r.maxOccupants() + " người");
            capacityHintLbl.setForeground(AppColors.SUCCESS);
        }
    }

    private void syncRoomRate() {
        RoomDTO r = (RoomDTO) roomCb.getSelectedItem();
        if (r != null) {
            rentF.setText(r.currentRate().toPlainString());
            depositF.setText(r.currentRate().toPlainString());
        }
    }

    private void updateTenantHint() {
        TenantDTO t = (TenantDTO) tenantCb.getSelectedItem();
        tenantHintLbl.setFont(AppFonts.SMALL_BOLD);
        if (t == null) {
            tenantHintLbl.setText("Chưa chọn khách");
            tenantHintLbl.setForeground(AppColors.textMuted());
        } else if (t.hasActiveContract()) {
            tenantHintLbl.setText("⚠ Đã có HĐ ACTIVE (chặn T02)");
            tenantHintLbl.setForeground(AppColors.DANGER);
        } else if (t.username() == null || t.username().isBlank()) {
            tenantHintLbl.setText("⚠ Chưa cấp tài khoản Portal (UC06)");
            tenantHintLbl.setForeground(AppColors.WARNING);
        } else {
            tenantHintLbl.setText("✓ Đủ điều kiện (" + t.username() + ")");
            tenantHintLbl.setForeground(AppColors.SUCCESS);
        }
    }

    private void submit() {
        try {
            RoomDTO r = (RoomDTO) roomCb.getSelectedItem();
            TenantDTO t = (TenantDTO) tenantCb.getSelectedItem();
            if (r == null) throw new IllegalArgumentException("Không có phòng trống khả dụng để lập hợp đồng.");
            if (t == null) throw new IllegalArgumentException("Vui lòng chọn khách thuê đại diện.");
            if (ValidationUtil.isBlank(contractNoF.getText())) throw new IllegalArgumentException("Vui lòng nhập số hợp đồng.");

            LocalDate start = ValidationUtil.parseDate(startF.getText(), "Ngày bắt đầu");
            LocalDate end = ValidationUtil.parseDate(endF.getText(), "Ngày kết thúc");
            String dateErr = ValidationUtil.validateContractDates(start, end, LocalDate.now());
            if (dateErr != null) throw new IllegalArgumentException(dateErr);

            BigDecimal rent = ValidationUtil.parseMoney(rentF.getText());
            BigDecimal dep = ValidationUtil.parseMoney(depositF.getText());
            BigDecimal e0 = ValidationUtil.parseDecimal(initElecF.getText(), "chỉ số điện ban đầu");
            BigDecimal w0 = ValidationUtil.parseDecimal(initWaterF.getText(), "chỉ số nước ban đầu");
            if (rent.signum() <= 0) throw new IllegalArgumentException("Giá thuê phải > 0.");
            if (dep.signum() < 0 || e0.signum() < 0 || w0.signum() < 0) {
                throw new IllegalArgumentException("Tiền cọc và chỉ số ban đầu không được âm.");
            }
            List<Long> memberIds = memberChecks.entrySet().stream()
                    .filter(en -> en.getValue().isSelected() && en.getKey() != t.id())
                    .map(Map.Entry::getKey).toList();
            if (1 + memberIds.size() > r.maxOccupants()) {
                throw new IllegalArgumentException("Tổng số người ở (" + (1 + memberIds.size())
                        + ") vượt quá sức chứa tối đa của phòng (" + r.maxOccupants() + ") – BR03.");
            }
            List<ServiceSelection> svcs = serviceChecks.entrySet().stream()
                    .filter(en -> en.getValue().isSelected())
                    .map(en -> new ServiceSelection(en.getKey(), 1)).toList();

            ContractDTO created = gateway.createContract(session, new CreateContractRequest(
                    contractNoF.getText().trim(), r.id(), t.id(), start, end, rent, dep, e0, w0, memberIds, svcs));
            DialogUtil.success(this, "Đã lập thành công hợp đồng " + created.contractNo()
                    + " cho phòng " + created.roomCode() + ". Tài khoản Portal của khách đã được kích hoạt.");
            if (onSuccess != null) onSuccess.run();
            dispose();
        } catch (Exception ex) {
            DialogUtil.error(this, ex);
        }
    }
}
