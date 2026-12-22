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
import java.awt.*;
import java.util.ArrayList;
import java.util.List;
import java.util.function.Consumer;
import java.util.function.Supplier;

/**
 * F02 / UC04: So do phong truc quan dang Grid Card theo trang thai + Them/Sua/Bao tri phong.
 */
public class RoomMapPanel extends JPanel {
    private final BackendGateway gateway;
    private final SessionContext session;
    private final Supplier<Long> branchSupplier;
    private final Consumer<Route> navigate;

    private final JComboBox<String> statusFilter = new JComboBox<>(new String[]{"Tất cả trạng thái", "Trống (AVAILABLE)", "Đang thuê (OCCUPIED)", "Bảo trì (MAINTENANCE)"});
    private final JTextField searchField = new JTextField(16);
    private final JPanel grid = new JPanel(new FlowLayout(FlowLayout.LEFT, 14, 14));
    private final JLabel statsLabel = new JLabel(" ");
    private List<RoomDTO> allRooms = new ArrayList<>();

    public RoomMapPanel(BackendGateway gateway, SessionContext session,
                        Supplier<Long> branchSupplier, Consumer<Route> navigate) {
        this.gateway = gateway;
        this.session = session;
        this.branchSupplier = branchSupplier;
        this.navigate = navigate;

        setLayout(new BorderLayout(0, 12));
        setOpaque(false);

        SectionHeader hdr = new SectionHeader("Sơ đồ & quản lý phòng trọ",
                "UC04 • Nhấn vào từng thẻ phòng để xem chi tiết, đổi bảo trì hoặc thao tác nhanh");
        if (session.isManager()) {
            JButton addBtn = AppTheme.primaryButton("Thêm phòng mới", AppIcons.Name.PLUS);
            addBtn.addActionListener(e -> openRoomForm(null));
            hdr.addAction(addBtn);
        }

        // Toolbar filter
        JPanel toolbar = AppTheme.cardPanel(new BorderLayout(12, 0));
        JPanel left = new JPanel(new FlowLayout(FlowLayout.LEFT, 10, 0));
        left.setOpaque(false);
        AppTheme.styleField(searchField, "Tìm mã phòng / khách...");
        searchField.addActionListener(e -> renderGrid());
        statusFilter.addActionListener(e -> renderGrid());
        JButton findBtn = AppTheme.secondaryButton("Lọc", AppIcons.Name.SEARCH);
        findBtn.addActionListener(e -> renderGrid());
        left.add(searchField);
        left.add(statusFilter);
        left.add(findBtn);

        statsLabel.setFont(AppFonts.SMALL_BOLD);
        statsLabel.setForeground(AppColors.textSecondary());
        toolbar.add(left, BorderLayout.WEST);
        toolbar.add(statsLabel, BorderLayout.EAST);

        grid.setOpaque(false);
        JPanel gridWrap = new JPanel(new BorderLayout());
        gridWrap.setOpaque(false);
        gridWrap.add(grid, BorderLayout.NORTH);

        JScrollPane scroll = new JScrollPane(gridWrap);
        scroll.setBorder(null);
        scroll.setOpaque(false);
        scroll.getViewport().setOpaque(false);
        scroll.getVerticalScrollBar().setUnitIncrement(16);

        JPanel body = new JPanel(new BorderLayout(0, 12));
        body.setOpaque(false);
        body.add(toolbar, BorderLayout.NORTH);
        body.add(scroll, BorderLayout.CENTER);

        add(hdr, BorderLayout.NORTH);
        add(body, BorderLayout.CENTER);
    }

    public void refresh() {
        try {
            allRooms = gateway.getRooms(session, branchSupplier.get());
            renderGrid();
        } catch (ServiceException e) {
            DialogUtil.error(this, e);
        }
    }

    private void renderGrid() {
        grid.removeAll();
        String kw = searchField.getText().trim().toLowerCase();
        int idx = statusFilter.getSelectedIndex();
        RoomStatus target = idx == 1 ? RoomStatus.AVAILABLE : (idx == 2 ? RoomStatus.OCCUPIED : (idx == 3 ? RoomStatus.MAINTENANCE : null));

        int avail = 0, occ = 0, maint = 0, shown = 0;
        for (RoomDTO r : allRooms) {
            if (r.status() == RoomStatus.AVAILABLE) avail++;
            else if (r.status() == RoomStatus.OCCUPIED) occ++;
            else maint++;

            if (target != null && r.status() != target) continue;
            if (!kw.isEmpty() && !r.roomCode().toLowerCase().contains(kw)
                    && (r.tenantName() == null || !r.tenantName().toLowerCase().contains(kw))) {
                continue;
            }
            grid.add(new RoomCard(r, this::openRoomDetail));
            shown++;
        }
        statsLabel.setText(String.format("Hiển thị %d/%d phòng  |  Trống: %d  •  Đang thuê: %d  •  Bảo trì: %d",
                shown, allRooms.size(), avail, occ, maint));
        grid.setPreferredSize(new Dimension(960, Math.max(200, ((shown + 3) / 4) * 148 + 20)));
        grid.revalidate();
        grid.repaint();
    }

    private void openRoomDetail(RoomDTO r) {
        JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this),
                "Chi tiết phòng " + r.roomCode() + " – " + r.branchName(), Dialog.ModalityType.APPLICATION_MODAL);
        d.setSize(430, 330);
        d.setLocationRelativeTo(this);

        JPanel info = new JPanel(new GridLayout(0, 2, 8, 8));
        info.setBorder(BorderFactory.createEmptyBorder(18, 22, 12, 22));
        info.add(new JLabel("Cơ sở:")); info.add(new JLabel(r.branchName()));
        info.add(new JLabel("Loại phòng:")); info.add(new JLabel(r.roomTypeName() + " (Tối đa " + r.maxOccupants() + " người)"));
        info.add(new JLabel("Tầng:")); info.add(new JLabel("Tầng " + r.floorNo()));
        info.add(new JLabel("Trạng thái:")); info.add(new StatusBadge(FormatUtil.roomStatusLabel(r.status()), StatusBadge.toneFor(r.status().name())));
        info.add(new JLabel("Giá niêm yết:")); info.add(new JLabel(FormatUtil.vnd(r.currentRate())));
        if (r.status() == RoomStatus.OCCUPIED) {
            info.add(new JLabel("Khách đại diện:")); info.add(new JLabel(r.tenantName() + " (" + r.tenantPhone() + ")"));
            info.add(new JLabel("Giá hợp đồng:")); info.add(new JLabel(FormatUtil.vnd(r.agreedRent())));
            info.add(new JLabel("Công nợ hiện tại:")); info.add(new JLabel(FormatUtil.vnd(r.totalDebt())));
        }

        JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 12));
        if (session.isManager() && r.status() != RoomStatus.OCCUPIED) {
            JButton editBtn = AppTheme.secondaryButton("Sửa / Đổi bảo trì", null);
            editBtn.addActionListener(e -> { d.dispose(); openRoomForm(r); });
            btns.add(editBtn);
        }
        if (session.isManager() && r.status() == RoomStatus.AVAILABLE) {
            JButton signBtn = AppTheme.primaryButton("Tới lập hợp đồng", AppIcons.Name.CONTRACT);
            signBtn.addActionListener(e -> { d.dispose(); navigate.accept(Route.CONTRACTS); });
            btns.add(signBtn);
        }
        if (r.status() == RoomStatus.OCCUPIED && Route.METER_READINGS.isAllowedFor(session.getRole())) {
            JButton mBtn = AppTheme.primaryButton("Ghi điện nước", AppIcons.Name.BOLT);
            mBtn.addActionListener(e -> { d.dispose(); navigate.accept(Route.METER_READINGS); });
            btns.add(mBtn);
        }
        JButton closeBtn = AppTheme.secondaryButton("Đóng", null);
        closeBtn.addActionListener(e -> d.dispose());
        btns.add(closeBtn);

        d.setLayout(new BorderLayout());
        d.add(info, BorderLayout.CENTER);
        d.add(btns, BorderLayout.SOUTH);
        d.setVisible(true);
    }

    private void openRoomForm(RoomDTO existing) {
        try {
            List<BranchDTO> branches = gateway.getBranches(session);
            List<RoomTypeDTO> types = gateway.getRoomTypes(session);
            JDialog d = new JDialog(SwingUtilities.getWindowAncestor(this),
                    existing == null ? "Thêm phòng trọ mới" : "Cập nhật phòng " + existing.roomCode(),
                    Dialog.ModalityType.APPLICATION_MODAL);
            d.setSize(440, 380);
            d.setLocationRelativeTo(this);

            JComboBox<BranchDTO> brCb = new JComboBox<>(branches.toArray(new BranchDTO[0]));
            JTextField codeF = new JTextField(existing != null ? existing.roomCode() : "");
            JComboBox<RoomTypeDTO> typeCb = new JComboBox<>(types.toArray(new RoomTypeDTO[0]));
            JSpinner floorSp = new JSpinner(new SpinnerNumberModel(existing != null ? existing.floorNo() : 1, 1, 30, 1));
            JComboBox<RoomStatus> statusCb = new JComboBox<>(new RoomStatus[]{RoomStatus.AVAILABLE, RoomStatus.MAINTENANCE});
            if (existing != null) {
                branches.stream().filter(b -> b.id() == existing.branchId()).findFirst().ifPresent(brCb::setSelectedItem);
                brCb.setEnabled(false);
                types.stream().filter(t -> t.id() == existing.roomTypeId()).findFirst().ifPresent(typeCb::setSelectedItem);
                statusCb.setSelectedItem(existing.status());
            }

            JPanel form = new JPanel(new GridLayout(10, 1, 0, 4));
            form.setBorder(BorderFactory.createEmptyBorder(16, 22, 10, 22));
            form.add(new JLabel("Cơ sở:")); form.add(brCb);
            form.add(new JLabel("Mã phòng (duy nhất trong cơ sở):")); form.add(codeF);
            form.add(new JLabel("Loại phòng:")); form.add(typeCb);
            form.add(new JLabel("Số tầng:")); form.add(floorSp);
            form.add(new JLabel("Trạng thái (không đặt OCCUPIED thủ công):")); form.add(statusCb);

            JPanel btns = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 10));
            JButton cancel = AppTheme.secondaryButton("Hủy", null);
            JButton save = AppTheme.primaryButton("Lưu phòng", AppIcons.Name.CHECK);
            cancel.addActionListener(e -> d.dispose());
            save.addActionListener(e -> {
                if (ValidationUtil.isBlank(codeF.getText())) {
                    DialogUtil.warning(d, "Vui lòng nhập mã phòng.");
                    return;
                }
                BranchDTO br = (BranchDTO) brCb.getSelectedItem();
                RoomTypeDTO rt = (RoomTypeDTO) typeCb.getSelectedItem();
                try {
                    gateway.saveRoom(session, br.id(), existing == null ? null : existing.id(),
                            codeF.getText().trim(), rt.id(), (int) floorSp.getValue(), (RoomStatus) statusCb.getSelectedItem());
                    DialogUtil.success(d, "Đã lưu thông tin phòng.");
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
}
