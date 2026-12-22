package ui.mock;

import ui.components.FormatUtil;
import ui.contract.BackendGateway;
import ui.contract.Models.*;
import ui.contract.ServiceException;
import ui.contract.SessionContext;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.*;
import java.util.concurrent.atomic.AtomicLong;
import java.util.stream.Collectors;

/**
 * Du lieu gia lap in-memory PHUC VU KIEM THU GIAO DIEN khi chua tich hop Backend JDBC cua Xuan Bac.
 * Tuan thu day du BR01-BR12 va cac ma loi SQL (50001-50160, 229) de UI phan hoi chan thuc.
 * Luon hien thi ro nhan "CHE DO DEMO - DU LIEU GIA LAP" tren giao dien.
 */
public class MockBackendAdapter implements BackendGateway {
    private final AtomicLong seq = new AtomicLong(1000);

    private final List<BranchDTO> branches = new ArrayList<>();
    private final List<RoomTypeDTO> roomTypes = new ArrayList<>();
    private final List<ServiceDTO> services = new ArrayList<>();
    private final List<StaffUserDTO> staffUsers = new ArrayList<>();
    private final Map<String, String> staffPasswords = new HashMap<>();
    private final List<RoomRecord> rooms = new ArrayList<>();
    private final List<RoomRateDTO> roomRates = new ArrayList<>();
    private final List<UtilityRateDTO> utilityRates = new ArrayList<>();
    private final List<TenantRecord> tenants = new ArrayList<>();
    private final Map<String, String> tenantPasswords = new HashMap<>();
    private final List<ContractDTO> contracts = new ArrayList<>();
    private final List<MeterReadingDTO> meterReadings = new ArrayList<>();
    private final List<InvoiceDTO> invoices = new ArrayList<>();
    private final List<MaintenanceTicketDTO> tickets = new ArrayList<>();

    private record RoomRecord(long id, long branchId, long roomTypeId, String roomCode, int floorNo, RoomStatus status) {}
    private record TenantRecord(long id, String citizenId, String username, String fullName, String phone,
                                String gender, LocalDate dob, String hometown, String tempResidenceStatus,
                                boolean portalActive) {}

    public MockBackendAdapter() {
        seed();
    }

    @Override public boolean isLiveDatabase() { return false; }

    @Override public String getConnectionLabel() {
        return "Chế độ Demo • Dữ liệu giả lập (chưa nối SQL Server)";
    }

    private void seed() {
        // 3 co so
        branches.add(new BranchDTO(1, "CS1", "Cầu Giấy", "Số 18 Phố Duy Tân, Cầu Giấy, Hà Nội", "02438881111", true));
        branches.add(new BranchDTO(2, "CS2", "Hà Đông", "Số 45 Đường Quang Trung, Hà Đông, Hà Nội", "02438882222", true));
        branches.add(new BranchDTO(3, "CS3", "Thanh Xuân", "Số 102 Nguyễn Trãi, Thanh Xuân, Hà Nội", "02438883333", true));

        // 3 loai phong
        roomTypes.add(new RoomTypeDTO(1, "DON", "Phòng đơn", new BigDecimal("20.0"), 2, "Phòng tiêu chuẩn đầy đủ vệ sinh khép kín"));
        roomTypes.add(new RoomTypeDTO(2, "DOI", "Phòng đôi", new BigDecimal("28.0"), 3, "Có ban công, gác xép và bếp nhỏ"));
        roomTypes.add(new RoomTypeDTO(3, "STUDIO", "Studio cao cấp", new BigDecimal("35.0"), 4, "Full nội thất điều hòa, máy giặt riêng"));

        // Dich vu dung chung
        services.add(new ServiceDTO(1, "RAC", "Vệ sinh & rác thải", "phòng", new BigDecimal("50000"), CalcMethod.PER_ROOM, true));
        services.add(new ServiceDTO(2, "NET", "Internet cáp quang", "phòng", new BigDecimal("100000"), CalcMethod.PER_ROOM, true));
        services.add(new ServiceDTO(3, "XE", "Gửi xe máy", "xe", new BigDecimal("100000"), CalcMethod.PER_PERSON, true));

        // Tai khoan nhan vien A01-A03 (mat khau demo: 123456)
        staffUsers.add(new StaffUserDTO(1, "admin", "Nguyễn Hồng Ánh", "0901000001", Role.ADMIN, true, List.of(1L, 2L, 3L)));
        staffUsers.add(new StaffUserDTO(2, "ql_caugiay", "Lê Văn Quản Lý", "0901000002", Role.MANAGER, true, List.of(1L)));
        staffUsers.add(new StaffUserDTO(3, "nv_caugiay", "Trần Thị Vận Hành", "0901000003", Role.STAFF, true, List.of(1L)));
        staffUsers.add(new StaffUserDTO(4, "ql_hadong", "Phạm Minh Tuấn", "0901000004", Role.MANAGER, true, List.of(2L)));
        staffUsers.add(new StaffUserDTO(5, "nv_hadong", "Vũ Lan Anh", "0901000005", Role.STAFF, true, List.of(2L)));
        staffUsers.add(new StaffUserDTO(6, "ql_thanhxuan", "Hoàng Đức Nam", "0901000006", Role.MANAGER, true, List.of(3L)));
        for (StaffUserDTO s : staffUsers) staffPasswords.put(s.username(), "123456");

        // Bang gia phong & dien nuoc
        long rrId = 1;
        for (BranchDTO b : branches) {
            BigDecimal add = BigDecimal.valueOf((b.id() - 1) * 200_000L);
            roomRates.add(new RoomRateDTO(rrId++, b.id(), b.name(), 1, "Phòng đơn", new BigDecimal("3500000").add(add), LocalDate.of(2026, 1, 1), null));
            roomRates.add(new RoomRateDTO(rrId++, b.id(), b.name(), 2, "Phòng đôi", new BigDecimal("4500000").add(add), LocalDate.of(2026, 1, 1), null));
            roomRates.add(new RoomRateDTO(rrId++, b.id(), b.name(), 3, "Studio cao cấp", new BigDecimal("5800000").add(add), LocalDate.of(2026, 1, 1), null));
        }
        long urId = 1;
        for (BranchDTO b : branches) {
            utilityRates.add(new UtilityRateDTO(urId++, b.id(), b.name(), UtilityType.ELECTRIC, new BigDecimal("3800"), LocalDate.of(2026, 1, 1), null));
            utilityRates.add(new UtilityRateDTO(urId++, b.id(), b.name(), UtilityType.WATER, new BigDecimal("25000"), LocalDate.of(2026, 1, 1), null));
        }

        // 30 phong (10 phong/co so, 2 tang, phong P201 o CS1 dung theo vi du de cuong)
        long rId = 1;
        String[] names = {
                "Nguyễn Văn An", "Trần Thị Bình", "Lê Hoàng Cường", "Phạm Thu Dung",
                "Đỗ Minh Đức", "Vũ Ngọc Hà", "Bùi Quang Huy", "Đặng Mai Hương",
                "Hồ Gia Khánh", "Ngô Thanh Lan", "Dương Quốc Long", "Lý Hải Minh",
                "Phan Bảo Ngọc", "Tạ Tuấn Phong", "Mai Kim Quyên", "Chu Tiến Sơn",
                "Trịnh Mỹ Tâm", "Đinh Hữu Thắng", "Lâm Khánh Vy", "Võ Nhật Xuân",
                "Cao Hải Yến", "Kiều Anh Dũng", "Đoàn Thanh Tùng", "Quách Gia Bảo"
        };
        int tIdx = 0;
        for (int bi = 1; bi <= 3; bi++) {
            for (int f = 1; f <= 2; f++) {
                for (int n = 1; n <= 5; n++) {
                    String code = "P" + (f == 1 ? 100 + n : 200 + n);
                    if (bi == 1 && f == 2 && n == 1) code = "P201";
                    long rtId = (n <= 2) ? 1 : (n <= 4 ? 2 : 3);
                    RoomStatus st = (n == 5 && f == 2) ? RoomStatus.MAINTENANCE
                            : (n == 4 && f == 2) ? RoomStatus.AVAILABLE : RoomStatus.OCCUPIED;
                    rooms.add(new RoomRecord(rId++, bi, rtId, code, f, st));
                }
            }
        }

        // Khach thue + Hop dong ACTIVE
        long tid = 1;
        long cid = 1;
        long mid = 1;
        long iid = 1;
        long pid = 1;
        for (RoomRecord r : rooms) {
            if (r.status() != RoomStatus.OCCUPIED) continue;
            String fullName = names[tIdx % names.length];
            String cccd = String.format("001202%06d", tid);
            String uname = (r.branchId() == 1 && r.roomCode().equals("P201")) ? "khach_p201" : "khach_" + tid;
            TenantRecord tr = new TenantRecord(tid, cccd, uname, fullName,
                    String.format("0912%06d", tid), (tIdx % 2 == 0 ? "Nam" : "Nữ"),
                    LocalDate.of(1998 + (tIdx % 6), 1 + (tIdx % 12), 10),
                    (tIdx % 2 == 0 ? "Hà Nội" : "Nam Định"), "REGISTERED", true);
            tenants.add(tr);
            tenantPasswords.put(uname, "123456");

            BigDecimal rent = getActiveRoomRate(r.branchId(), r.roomTypeId());
            if (r.branchId() == 1 && r.roomCode().equals("P201")) rent = new BigDecimal("3500000");
            List<ContractMemberDTO> members = new ArrayList<>();
            List<ContractServiceDTO> cSvcs = new ArrayList<>(List.of(
                    new ContractServiceDTO(1, "Vệ sinh & rác thải", "phòng", new BigDecimal("50000"), 1, CalcMethod.PER_ROOM, LocalDate.of(2026, 6, 1), null),
                    new ContractServiceDTO(2, "Internet cáp quang", "phòng", new BigDecimal("100000"), 1, CalcMethod.PER_ROOM, LocalDate.of(2026, 6, 1), null),
                    new ContractServiceDTO(3, "Gửi xe máy", "xe", new BigDecimal("100000"), 1, CalcMethod.PER_PERSON, LocalDate.of(2026, 6, 1), null)
            ));
            if (r.branchId() == 1 && r.roomCode().equals("P201")) {
                members.add(new ContractMemberDTO(901, "Nguyễn Minh Khôi", "001202000901", "0988777666", LocalDate.of(2026, 6, 1), null));
            }
            BranchDTO br = branchById(r.branchId());
            ContractDTO c = new ContractDTO(cid, String.format("HD%04d", cid), r.branchId(), br.name(),
                    r.id(), r.roomCode(), tr.id(), tr.fullName(), tr.phone(),
                    LocalDate.of(2026, 6, 1), LocalDate.of(2027, 6, 1), rent,
                    new BigDecimal("1000"), new BigDecimal("20"), rent, BigDecimal.ZERO,
                    null, null, null, ContractStatus.ACTIVE, r.branchId() == 1 ? 2 : (r.branchId() == 2 ? 4 : 6),
                    members, cSvcs);
            contracts.add(c);

            // Chi so dien nuoc thang 10 & 11/2026
            BigDecimal eOld10 = new BigDecimal(1130 + (tIdx % 5) * 20);
            BigDecimal eNew10 = eOld10.add(new BigDecimal(120));
            BigDecimal wOld10 = new BigDecimal(32);
            BigDecimal wNew10 = new BigDecimal(40);
            if (r.branchId() == 1 && r.roomCode().equals("P201")) {
                eOld10 = new BigDecimal("1130"); eNew10 = new BigDecimal("1250");
                wOld10 = new BigDecimal("32"); wNew10 = new BigDecimal("40");
            }
            meterReadings.add(new MeterReadingDTO(mid++, cid, c.contractNo(), r.branchId(), br.name(), r.roomCode(), r.floorNo(),
                    tr.fullName(), 2026, 10, eOld10, eNew10, BigDecimal.ZERO, wOld10, wNew10, BigDecimal.ZERO,
                    null, LocalDateTime.of(2026, 10, 31, 18, 0), "Trần Thị Vận Hành", true));

            BigDecimal eNew11 = eNew10.add(new BigDecimal(120 + (r.roomCode().equals("P201") ? 0 : (tIdx % 4) * 25)));
            BigDecimal wNew11 = wNew10.add(new BigDecimal(8 + (r.roomCode().equals("P201") ? 0 : tIdx % 5)));
            meterReadings.add(new MeterReadingDTO(mid++, cid, c.contractNo(), r.branchId(), br.name(), r.roomCode(), r.floorNo(),
                    tr.fullName(), 2026, 11, eNew10, eNew11, BigDecimal.ZERO, wNew10, wNew11, BigDecimal.ZERO,
                    null, LocalDateTime.of(2026, 11, 30, 17, 30), "Trần Thị Vận Hành", true));

            // Hoa don thang 11/2026 (P201 dung chuan de cuong: 3.500k + 456k + 200k + 250k = 4.406.000 d)
            BigDecimal eQty = eNew11.subtract(eNew10);
            BigDecimal wQty = wNew11.subtract(wNew10);
            BigDecimal eAmt = eQty.multiply(new BigDecimal("3800"));
            BigDecimal wAmt = wQty.multiply(new BigDecimal("25000"));
            BigDecimal svcAmt = new BigDecimal("250000");
            BigDecimal total = rent.add(eAmt).add(wAmt).add(svcAmt);
            List<InvoiceLineDTO> lines = List.of(
                    new InvoiceLineDTO(1, "RENT", "Tiền phòng tháng 11/2026", BigDecimal.ONE, rent, rent),
                    new InvoiceLineDTO(2, "ELECTRIC", "Điện tiêu thụ (" + FormatUtil.number(eQty) + " kWh)", eQty, new BigDecimal("3800"), eAmt),
                    new InvoiceLineDTO(3, "WATER", "Nước tiêu thụ (" + FormatUtil.number(wQty) + " m³)", wQty, new BigDecimal("25000"), wAmt),
                    new InvoiceLineDTO(4, "SERVICE", "Dịch vụ cố định (Rác + Internet + Gửi xe)", BigDecimal.ONE, svcAmt, svcAmt)
            );
            String invNo = String.format("INV-202611-%03d", iid);
            List<PaymentDTO> invPays = new ArrayList<>();
            BigDecimal paid;
            InvoiceStatus invSt;
            if (r.branchId() == 1 && r.roomCode().equals("P201")) {
                paid = new BigDecimal("3000000");
                invSt = InvoiceStatus.PARTIALLY_PAID;
                invPays.add(new PaymentDTO(pid++, "PT-202612-001", iid, invNo, paid,
                        PaymentMethod.TRANSFER, LocalDateTime.of(2026, 12, 2, 10, 15),
                        "Trần Thị Vận Hành", "Chuyển khoản đợt 1 (còn 1.406.000đ)"));
            } else if (tIdx % 4 == 0) {
                paid = BigDecimal.ZERO;
                invSt = InvoiceStatus.UNPAID;
            } else if (tIdx % 5 == 0) {
                paid = new BigDecimal("2000000");
                invSt = InvoiceStatus.PARTIALLY_PAID;
                invPays.add(new PaymentDTO(pid++, String.format("PT-202612-%03d", pid), iid, invNo, paid,
                        PaymentMethod.CASH, LocalDateTime.of(2026, 12, 3, 14, 20), "Nhân viên cơ sở", "Nộp đợt 1"));
            } else {
                paid = total;
                invSt = InvoiceStatus.PAID;
                invPays.add(new PaymentDTO(pid++, String.format("PT-202612-%03d", pid), iid, invNo, paid,
                        PaymentMethod.TRANSFER, LocalDateTime.of(2026, 12, 4, 9, 0), "Nhân viên cơ sở", "Thanh toán đủ"));
            }
            invoices.add(new InvoiceDTO(iid++, invNo, cid, c.contractNo(), r.branchId(), br.name(), r.roomCode(),
                    tr.fullName(), 2026, 11, LocalDate.of(2026, 11, 1), LocalDate.of(2026, 11, 30),
                    total, paid, invSt, LocalDateTime.of(2026, 11, 30, 19, 0),
                    LocalDate.of(2026, 12, 5), lines, invPays));

            // Hoa don thang 10/2026 da PAID
            BigDecimal total10 = rent.add(new BigDecimal("456000")).add(new BigDecimal("200000")).add(svcAmt);
            String invNo10 = String.format("INV-202610-%03d", iid);
            List<InvoiceLineDTO> lines10 = List.of(
                    new InvoiceLineDTO(1, "RENT", "Tiền phòng tháng 10/2026", BigDecimal.ONE, rent, rent),
                    new InvoiceLineDTO(2, "ELECTRIC", "Điện tiêu thụ (120,0 kWh)", new BigDecimal("120"), new BigDecimal("3800"), new BigDecimal("456000")),
                    new InvoiceLineDTO(3, "WATER", "Nước tiêu thụ (8,0 m³)", new BigDecimal("8"), new BigDecimal("25000"), new BigDecimal("200000")),
                    new InvoiceLineDTO(4, "SERVICE", "Dịch vụ cố định", BigDecimal.ONE, svcAmt, svcAmt)
            );
            invoices.add(new InvoiceDTO(iid++, invNo10, cid, c.contractNo(), r.branchId(), br.name(), r.roomCode(),
                    tr.fullName(), 2026, 10, LocalDate.of(2026, 10, 1), LocalDate.of(2026, 10, 31),
                    total10, total10, InvoiceStatus.PAID, LocalDateTime.of(2026, 10, 31, 19, 0),
                    LocalDate.of(2026, 11, 5), lines10,
                    List.of(new PaymentDTO(pid++, String.format("PT-202611-%03d", pid), iid - 1, invNo10, total10,
                            PaymentMethod.TRANSFER, LocalDateTime.of(2026, 11, 3, 15, 0), "Nhân viên cơ sở", "Thanh toán kỳ 10"))));

            cid++;
            tid++;
            tIdx++;
        }

        // Them 2 khach thue chua co hop dong de test lap hop dong (1 da co tai khoan, 1 chua co)
        tenants.add(new TenantRecord(tid++, "001202000098", "khach_moi98", "Lê Thị Hồng Nhung",
                "0933111222", "Nữ", LocalDate.of(2001, 5, 14), "Hải Phòng", "PENDING", false));
        tenantPasswords.put("khach_moi98", "123456");
        tenants.add(new TenantRecord(tid++, "001202000099", null, "Trần Quốc Bảo",
                "0933111333", "Nam", LocalDate.of(2000, 9, 20), "Nghệ An", "PENDING", false));

        // 1 hop dong da thanh ly de doi soat quy coc
        contracts.add(new ContractDTO(cid++, "HD0000-OLD", 1, "Cầu Giấy", 9, "P204", 999,
                "Nguyễn Thế Anh", "0977000111", LocalDate.of(2025, 10, 1), LocalDate.of(2026, 10, 1),
                new BigDecimal("4500000"), new BigDecimal("500"), new BigDecimal("10"),
                new BigDecimal("4500000"), new BigDecimal("300000"), "Sơn lại mảng tường bị xước",
                new BigDecimal("4200000"), LocalDateTime.of(2026, 10, 2, 10, 0),
                ContractStatus.TERMINATED, 2, List.of(), List.of()));

        // Phieu su co mau (du PENDING, IN_PROGRESS, RESOLVED)
        ContractDTO p201 = contracts.stream().filter(c -> c.roomCode().equals("P201") && c.branchId() == 1).findFirst().orElse(contracts.get(0));
        tickets.add(new MaintenanceTicketDTO(1, "SC-202612-001", 1, "Cầu Giấy", p201.roomId(), "P201", p201.id(), p201.tenantName(),
                ReportedByType.TENANT, null, null, "Điện", "Đèn LED nhà vệ sinh chập chờn", "Bật công tắc đèn nhấp nháy liên tục vào buổi tối.",
                BigDecimal.ZERO, PayerType.OWNER, null, null, TicketStatus.PENDING,
                LocalDateTime.of(2026, 12, 19, 20, 10), null));
        tickets.add(new MaintenanceTicketDTO(2, "SC-202612-002", 1, "Cầu Giấy", p201.roomId(), "P201", p201.id(), p201.tenantName(),
                ReportedByType.TENANT, 3L, "Trần Thị Vận Hành", "Nước", "Vòi rửa mặt bị rò nước", "Rò nhỏ dưới khớp nối dây cấp.",
                BigDecimal.ZERO, PayerType.OWNER, null, null, TicketStatus.IN_PROGRESS,
                LocalDateTime.of(2026, 12, 18, 8, 30), null));
        tickets.add(new MaintenanceTicketDTO(3, "SC-202611-003", 1, "Cầu Giấy", 1, "P101", 1L, "Nguyễn Văn An",
                ReportedByType.STAFF, 3L, "Trần Thị Vận Hành", "Điều hòa", "Bảo dưỡng và nạp gas điều hòa", "Làm lạnh yếu",
                new BigDecimal("450000"), PayerType.OWNER, null, null, TicketStatus.RESOLVED,
                LocalDateTime.of(2026, 11, 10, 9, 0), LocalDateTime.of(2026, 11, 11, 15, 0)));
        tickets.add(new MaintenanceTicketDTO(4, "SC-202611-004", 2, "Hà Đông", 11, "P101", 9L, "Hồ Gia Khánh",
                ReportedByType.TENANT, 5L, "Vũ Lan Anh", "Cửa / Khóa", "Thay tay nắm cửa phòng tắm", "Khách làm gãy tay nắm inox",
                new BigDecimal("250000"), PayerType.TENANT, ChargeMethod.DEPOSIT, null, TicketStatus.RESOLVED,
                LocalDateTime.of(2026, 11, 20, 11, 0), LocalDateTime.of(2026, 11, 21, 16, 0)));
        tickets.add(new MaintenanceTicketDTO(5, "SC-202612-005", 3, "Thanh Xuân", 30, "P205", null, null,
                ReportedByType.STAFF, null, null, "Điện", "Kiểm tra aptomat tổng phòng trống", "Phòng đang bảo trì định kỳ",
                BigDecimal.ZERO, PayerType.OWNER, null, null, TicketStatus.PENDING,
                LocalDateTime.of(2026, 12, 20, 10, 0), null));
    }

    private BranchDTO branchById(long id) {
        return branches.stream().filter(b -> b.id() == id).findFirst().orElseThrow();
    }

    private RoomTypeDTO roomTypeById(long id) {
        return roomTypes.stream().filter(rt -> rt.id() == id).findFirst().orElseThrow();
    }

    private BigDecimal getActiveRoomRate(long branchId, long roomTypeId) {
        return roomRates.stream()
                .filter(rr -> rr.branchId() == branchId && rr.roomTypeId() == roomTypeId && rr.validTo() == null)
                .map(RoomRateDTO::monthlyPrice)
                .findFirst().orElse(new BigDecimal("3500000"));
    }

    private BigDecimal getActiveUtilityRate(long branchId, UtilityType type) {
        return utilityRates.stream()
                .filter(ur -> ur.branchId() == branchId && ur.utilityType() == type && ur.validTo() == null)
                .map(UtilityRateDTO::unitPrice)
                .findFirst().orElse(type == UtilityType.ELECTRIC ? new BigDecimal("3800") : new BigDecimal("25000"));
    }

    private void requireEmployee(SessionContext session) throws ServiceException {
        if (session == null || !session.isEmployee()) throw new ServiceException(229, "Chức năng chỉ dành cho nhân viên.");
    }

    private void requireRole(SessionContext session, Role... roles) throws ServiceException {
        if (session == null) throw new ServiceException(229, "Phiên đăng nhập không hợp lệ.");
        for (Role r : roles) if (session.getRole() == r) return;
        throw new ServiceException(229, "Vai trò " + session.getRoleDisplay() + " không có quyền thực hiện thao tác này.");
    }

    private void requireBranchScope(SessionContext session, long branchId) throws ServiceException {
        if (!session.canAccessBranch(branchId)) {
            throw new ServiceException(50100, "Bạn không có quyền truy cập hoặc thao tác trên cơ sở này (BR01 / T09).");
        }
    }

    private RoomDTO toRoomDTO(RoomRecord r) {
        BranchDTO b = branchById(r.branchId());
        RoomTypeDTO rt = roomTypeById(r.roomTypeId());
        ContractDTO active = contracts.stream()
                .filter(c -> c.roomId() == r.id() && c.status() == ContractStatus.ACTIVE)
                .findFirst().orElse(null);
        BigDecimal debt = BigDecimal.ZERO;
        if (active != null) {
            debt = invoices.stream()
                    .filter(i -> i.contractId() == active.id() && i.status() != InvoiceStatus.CANCELLED)
                    .map(InvoiceDTO::remainingDebt)
                    .reduce(BigDecimal.ZERO, BigDecimal::add);
        }
        return new RoomDTO(r.id(), r.branchId(), b.name(), r.roomTypeId(), rt.name(), rt.maxOccupants(),
                r.roomCode(), r.floorNo(), r.status(), getActiveRoomRate(r.branchId(), r.roomTypeId()),
                active != null ? active.id() : null,
                active != null ? active.tenantName() : null,
                active != null ? active.tenantPhone() : null,
                active != null ? active.agreedRent() : null,
                debt);
    }

    private TenantDTO toTenantDTO(TenantRecord t) {
        ContractDTO active = contracts.stream()
                .filter(c -> c.tenantId() == t.id() && c.status() == ContractStatus.ACTIVE)
                .findFirst().orElse(null);
        return new TenantDTO(t.id(), t.citizenId(), t.username(), t.fullName(), t.phone(),
                t.gender(), t.dob(), t.hometown(), t.tempResidenceStatus(), t.portalActive(),
                active != null, active != null ? active.branchId() : null);
    }

    // =========================================================================
    // AUTH (UC01)
    // =========================================================================
    @Override
    public SessionContext loginStaff(String username, String password) throws ServiceException {
        if (username == null || username.isBlank() || password == null || password.isBlank()) {
            throw new ServiceException("Vui lòng nhập đầy đủ tên đăng nhập và mật khẩu.");
        }
        StaffUserDTO u = staffUsers.stream()
                .filter(s -> s.username().equalsIgnoreCase(username.trim()))
                .findFirst().orElse(null);
        if (u == null || !Objects.equals(staffPasswords.get(u.username()), password)) {
            throw new ServiceException("Sai tên đăng nhập hoặc mật khẩu.");
        }
        if (!u.active()) throw new ServiceException("Tài khoản đã bị khóa.");
        return new SessionContext(ActorType.STAFF, u.role(), u.id(), u.username(), u.fullName(), u.branchIds(), null);
    }

    @Override
    public SessionContext loginTenant(String username, String password) throws ServiceException {
        if (username == null || username.isBlank() || password == null || password.isBlank()) {
            throw new ServiceException("Vui lòng nhập đầy đủ tên đăng nhập và mật khẩu.");
        }
        TenantRecord t = tenants.stream()
                .filter(x -> x.username() != null && x.username().equalsIgnoreCase(username.trim()))
                .findFirst().orElse(null);
        if (t == null || !Objects.equals(tenantPasswords.get(t.username()), password)) {
            throw new ServiceException("Sai tên đăng nhập hoặc mật khẩu.");
        }
        if (!t.portalActive()) throw new ServiceException("Tài khoản cổng khách thuê chưa được kích hoạt.");
        Long activeCid = contracts.stream()
                .filter(c -> c.tenantId() == t.id() && c.status() == ContractStatus.ACTIVE)
                .map(ContractDTO::id).findFirst().orElse(null);
        return new SessionContext(ActorType.TENANT, Role.TENANT, t.id(), t.username(), t.fullName(), List.of(), activeCid);
    }

    @Override
    public void changePassword(SessionContext session, String oldPassword, String newPassword) throws ServiceException {
        if (newPassword == null || newPassword.length() < 6) {
            throw new ServiceException("Mật khẩu mới phải có ít nhất 6 ký tự.");
        }
        Map<String, String> map = session.isEmployee() ? staffPasswords : tenantPasswords;
        if (!Objects.equals(map.get(session.getUsername()), oldPassword)) {
            throw new ServiceException("Mật khẩu hiện tại không đúng.");
        }
        map.put(session.getUsername(), newPassword);
    }

    // =========================================================================
    // ADMIN: STAFF, BRANCHES, SERVICES, ROOMS, RATES
    // =========================================================================
    @Override
    public List<StaffUserDTO> getStaffUsers(SessionContext session) throws ServiceException {
        requireRole(session, Role.ADMIN);
        return new ArrayList<>(staffUsers);
    }

    @Override
    public StaffUserDTO saveStaff(SessionContext session, StaffUserDTO dto, String rawPassword) throws ServiceException {
        requireRole(session, Role.ADMIN);
        if (dto.id() == 0) {
            boolean dup = staffUsers.stream().anyMatch(s -> s.username().equalsIgnoreCase(dto.username()));
            if (dup) throw new ServiceException(2627, "Tên đăng nhập đã tồn tại.");
            if (rawPassword == null || rawPassword.length() < 6) throw new ServiceException("Mật khẩu ban đầu tối thiểu 6 ký tự.");
            StaffUserDTO created = new StaffUserDTO(seq.incrementAndGet(), dto.username().trim(), dto.fullName().trim(),
                    dto.phone(), dto.role(), dto.active(), dto.branchIds());
            staffUsers.add(created);
            staffPasswords.put(created.username(), rawPassword);
            return created;
        } else {
            StaffUserDTO old = staffUsers.stream().filter(s -> s.id() == dto.id()).findFirst()
                    .orElseThrow(() -> new ServiceException(50904, "Không tìm thấy tài khoản."));
            long activeAdmins = staffUsers.stream().filter(s -> s.role() == Role.ADMIN && s.active()).count();
            if (old.role() == Role.ADMIN && old.active() && activeAdmins <= 1 && (!dto.active() || dto.role() != Role.ADMIN)) {
                throw new ServiceException("Không được khóa hoặc hạ vai trò của tài khoản ADMIN đang hoạt động cuối cùng (UC02 A2).");
            }
            staffUsers.remove(old);
            StaffUserDTO updated = new StaffUserDTO(old.id(), old.username(), dto.fullName().trim(),
                    dto.phone(), dto.role(), dto.active(), dto.branchIds());
            staffUsers.add(updated);
            if (rawPassword != null && !rawPassword.isBlank()) staffPasswords.put(updated.username(), rawPassword);
            return updated;
        }
    }

    @Override
    public List<BranchDTO> getBranches(SessionContext session) throws ServiceException {
        requireEmployee(session);
        return branches.stream().filter(b -> session.canAccessBranch(b.id())).toList();
    }

    @Override
    public BranchDTO saveBranch(SessionContext session, BranchDTO dto) throws ServiceException {
        requireRole(session, Role.ADMIN);
        if (dto.id() == 0) {
            if (branches.stream().anyMatch(b -> b.code().equalsIgnoreCase(dto.code()))) {
                throw new ServiceException(2627, "Mã cơ sở đã tồn tại (BR02).");
            }
            BranchDTO created = new BranchDTO(seq.incrementAndGet(), dto.code().trim().toUpperCase(),
                    dto.name().trim(), dto.address().trim(), dto.phone().trim(), dto.active());
            branches.add(created);
            return created;
        } else {
            if (!dto.active()) {
                boolean hasActive = contracts.stream().anyMatch(c -> c.branchId() == dto.id() && c.status() == ContractStatus.ACTIVE);
                if (hasActive) {
                    throw new ServiceException("Không thể tạm ngừng cơ sở đang còn hợp đồng hiệu lực (UC03 A2).");
                }
            }
            branches.removeIf(b -> b.id() == dto.id());
            BranchDTO updated = new BranchDTO(dto.id(), dto.code(), dto.name().trim(), dto.address().trim(), dto.phone().trim(), dto.active());
            branches.add(updated);
            branches.sort(Comparator.comparingLong(BranchDTO::id));
            return updated;
        }
    }

    @Override
    public List<RoomTypeDTO> getRoomTypes(SessionContext session) throws ServiceException {
        requireEmployee(session);
        return new ArrayList<>(roomTypes);
    }

    @Override
    public List<RoomDTO> getRooms(SessionContext session, Long branchId) throws ServiceException {
        requireEmployee(session);
        if (branchId != null) requireBranchScope(session, branchId);
        return rooms.stream()
                .filter(r -> session.canAccessBranch(r.branchId()))
                .filter(r -> branchId == null || r.branchId() == branchId)
                .map(this::toRoomDTO)
                .sorted(Comparator.comparingLong(RoomDTO::branchId).thenComparing(RoomDTO::floorNo).thenComparing(RoomDTO::roomCode))
                .toList();
    }

    @Override
    public RoomDTO saveRoom(SessionContext session, long branchId, Long roomId, String roomCode,
                            long roomTypeId, int floorNo, RoomStatus status) throws ServiceException {
        requireRole(session, Role.MANAGER);
        requireBranchScope(session, branchId);
        if (status == RoomStatus.OCCUPIED) {
            throw new ServiceException(50906, "Chỉ hợp đồng mới được chuyển phòng sang Đang thuê (UC04 E4).");
        }
        if (roomId == null) {
            boolean dup = rooms.stream().anyMatch(r -> r.branchId() == branchId && r.roomCode().equalsIgnoreCase(roomCode));
            if (dup) throw new ServiceException(2627, "Mã phòng đã tồn tại trong cơ sở này (BR02).");
            RoomRecord rec = new RoomRecord(seq.incrementAndGet(), branchId, roomTypeId, roomCode.trim().toUpperCase(), floorNo, status);
            rooms.add(rec);
            return toRoomDTO(rec);
        } else {
            RoomRecord old = rooms.stream().filter(r -> r.id() == roomId).findFirst()
                    .orElseThrow(() -> new ServiceException("Không tìm thấy phòng."));
            if (old.status() == RoomStatus.OCCUPIED) {
                throw new ServiceException(50906, "Không thể sửa hoặc đổi trạng thái thủ công của phòng đang thuê.");
            }
            rooms.remove(old);
            RoomRecord updated = new RoomRecord(old.id(), branchId, roomTypeId, roomCode.trim().toUpperCase(), floorNo, status);
            rooms.add(updated);
            return toRoomDTO(updated);
        }
    }

    @Override
    public List<ServiceDTO> getServices(SessionContext session) throws ServiceException {
        requireEmployee(session);
        return new ArrayList<>(services);
    }

    @Override
    public ServiceDTO saveService(SessionContext session, ServiceDTO dto) throws ServiceException {
        requireRole(session, Role.ADMIN);
        if (dto.id() == 0) {
            if (services.stream().anyMatch(s -> s.code().equalsIgnoreCase(dto.code()))) {
                throw new ServiceException(2627, "Mã dịch vụ đã tồn tại.");
            }
            ServiceDTO c = new ServiceDTO(seq.incrementAndGet(), dto.code().trim().toUpperCase(),
                    dto.name().trim(), dto.unit().trim(), dto.defaultPrice(), dto.calcMethod(), dto.active());
            services.add(c);
            return c;
        }
        services.removeIf(s -> s.id() == dto.id());
        ServiceDTO u = new ServiceDTO(dto.id(), dto.code(), dto.name().trim(), dto.unit().trim(),
                dto.defaultPrice(), dto.calcMethod(), dto.active());
        services.add(u);
        services.sort(Comparator.comparingLong(ServiceDTO::id));
        return u;
    }

    @Override
    public List<RoomRateDTO> getRoomRates(SessionContext session, Long branchId) throws ServiceException {
        requireRole(session, Role.ADMIN, Role.MANAGER);
        if (branchId != null) requireBranchScope(session, branchId);
        return roomRates.stream()
                .filter(rr -> session.canAccessBranch(rr.branchId()))
                .filter(rr -> branchId == null || rr.branchId() == branchId)
                .sorted(Comparator.comparingLong(RoomRateDTO::branchId)
                        .thenComparingLong(RoomRateDTO::roomTypeId)
                        .thenComparing(RoomRateDTO::validFrom, Comparator.reverseOrder()))
                .toList();
    }

    @Override
    public RoomRateDTO setRoomRate(SessionContext session, long branchId, long roomTypeId,
                                   BigDecimal monthlyPrice, LocalDate validFrom) throws ServiceException {
        requireRole(session, Role.MANAGER);
        requireBranchScope(session, branchId);
        if (monthlyPrice.signum() <= 0) throw new ServiceException("Giá thuê phòng phải lớn hơn 0.");
        if (validFrom.isBefore(LocalDate.now())) throw new ServiceException(50907, "Không được đổi giá hồi tố về ngày quá khứ.");
        List<RoomRateDTO> current = roomRates.stream()
                .filter(rr -> rr.branchId() == branchId && rr.roomTypeId() == roomTypeId).toList();
        for (RoomRateDTO rr : current) {
            if (rr.validTo() == null && !rr.validFrom().isBefore(validFrom)) {
                throw new ServiceException(50001, "Thời gian áp dụng giá phòng bị trùng hoặc nhỏ hơn mốc giá hiện hành (BR05).");
            }
        }
        roomRates.replaceAll(rr -> (rr.branchId() == branchId && rr.roomTypeId() == roomTypeId && rr.validTo() == null)
                ? new RoomRateDTO(rr.id(), rr.branchId(), rr.branchName(), rr.roomTypeId(), rr.roomTypeName(), rr.monthlyPrice(), rr.validFrom(), validFrom)
                : rr);
        RoomRateDTO added = new RoomRateDTO(seq.incrementAndGet(), branchId, branchById(branchId).name(),
                roomTypeId, roomTypeById(roomTypeId).name(), monthlyPrice, validFrom, null);
        roomRates.add(added);
        return added;
    }

    @Override
    public List<UtilityRateDTO> getUtilityRates(SessionContext session, Long branchId) throws ServiceException {
        requireRole(session, Role.ADMIN, Role.MANAGER);
        if (branchId != null) requireBranchScope(session, branchId);
        return utilityRates.stream()
                .filter(ur -> session.canAccessBranch(ur.branchId()))
                .filter(ur -> branchId == null || ur.branchId() == branchId)
                .sorted(Comparator.comparingLong(UtilityRateDTO::branchId)
                        .thenComparing(UtilityRateDTO::utilityType)
                        .thenComparing(UtilityRateDTO::validFrom, Comparator.reverseOrder()))
                .toList();
    }

    @Override
    public UtilityRateDTO setUtilityRate(SessionContext session, long branchId, UtilityType utilityType,
                                         BigDecimal unitPrice, LocalDate validFrom) throws ServiceException {
        requireRole(session, Role.MANAGER);
        requireBranchScope(session, branchId);
        if (unitPrice.signum() < 0) throw new ServiceException("Đơn giá không được âm.");
        if (validFrom.getDayOfMonth() != 1) {
            throw new ServiceException(547, "Đơn giá điện, nước chỉ được thay đổi từ ngày mùng 1 đầu tháng (BR05 / CK_fix_utility_rates).");
        }
        if (validFrom.isBefore(LocalDate.now())) {
            throw new ServiceException(50907, "Không được đổi giá điện nước hồi tố.");
        }
        for (UtilityRateDTO ur : utilityRates) {
            if (ur.branchId() == branchId && ur.utilityType() == utilityType && ur.validTo() == null && !ur.validFrom().isBefore(validFrom)) {
                throw new ServiceException(50002, "Thời gian áp dụng đơn giá điện nước bị trùng (BR05).");
            }
        }
        utilityRates.replaceAll(ur -> (ur.branchId() == branchId && ur.utilityType() == utilityType && ur.validTo() == null)
                ? new UtilityRateDTO(ur.id(), ur.branchId(), ur.branchName(), ur.utilityType(), ur.unitPrice(), ur.validFrom(), validFrom)
                : ur);
        UtilityRateDTO added = new UtilityRateDTO(seq.incrementAndGet(), branchId, branchById(branchId).name(),
                utilityType, unitPrice, validFrom, null);
        utilityRates.add(added);
        return added;
    }

    // =========================================================================
    // TENANTS & CONTRACTS (UC06-UC08)
    // =========================================================================
    @Override
    public List<TenantDTO> getTenants(SessionContext session, Long branchId, String keyword) throws ServiceException {
        requireEmployee(session);
        String kw = keyword == null ? "" : keyword.trim().toLowerCase(Locale.ROOT);
        return tenants.stream()
                .map(this::toTenantDTO)
                .filter(t -> branchId == null || t.activeBranchId() == null || Objects.equals(t.activeBranchId(), branchId))
                .filter(t -> kw.isEmpty()
                        || t.citizenId().toLowerCase(Locale.ROOT).contains(kw)
                        || t.fullName().toLowerCase(Locale.ROOT).contains(kw)
                        || t.phone().toLowerCase(Locale.ROOT).contains(kw))
                .toList();
    }

    @Override
    public TenantDTO findTenantByCitizenId(SessionContext session, String citizenId) throws ServiceException {
        requireEmployee(session);
        return tenants.stream().filter(t -> t.citizenId().equals(citizenId.trim())).findFirst()
                .map(this::toTenantDTO).orElse(null);
    }

    @Override
    public TenantDTO saveTenant(SessionContext session, long branchId, TenantDTO dto,
                                String username, String rawPassword) throws ServiceException {
        requireRole(session, Role.MANAGER, Role.STAFF);
        requireBranchScope(session, branchId);
        if (dto.id() == 0) {
            if (tenants.stream().anyMatch(t -> t.citizenId().equals(dto.citizenId().trim()))) {
                throw new ServiceException(2627, "Số CCCD này đã tồn tại trên hệ thống toàn chuỗi (BR02).");
            }
            if (username != null && !username.isBlank()) {
                if (tenants.stream().anyMatch(t -> username.equalsIgnoreCase(t.username()))) {
                    throw new ServiceException(2627, "Tên đăng nhập khách thuê đã tồn tại.");
                }
                if (rawPassword == null || rawPassword.length() < 6) {
                    throw new ServiceException("Mật khẩu cấp cho khách thuê tối thiểu 6 ký tự.");
                }
            }
            TenantRecord rec = new TenantRecord(seq.incrementAndGet(), dto.citizenId().trim(),
                    (username == null || username.isBlank()) ? null : username.trim(),
                    dto.fullName().trim(), dto.phone().trim(), dto.gender(), dto.dob(), dto.hometown(),
                    dto.tempResidenceStatus(), false);
            tenants.add(rec);
            if (rec.username() != null) tenantPasswords.put(rec.username(), rawPassword);
            return toTenantDTO(rec);
        } else {
            TenantRecord old = tenants.stream().filter(t -> t.id() == dto.id()).findFirst()
                    .orElseThrow(() -> new ServiceException("Không tìm thấy hồ sơ khách thuê."));
            String finalUname = (username != null && !username.isBlank()) ? username.trim() : old.username();
            if (username != null && !username.isBlank() && !username.equalsIgnoreCase(old.username())) {
                if (tenants.stream().anyMatch(t -> t.id() != old.id() && username.equalsIgnoreCase(t.username()))) {
                    throw new ServiceException(2627, "Tên đăng nhập đã tồn tại.");
                }
            }
            tenants.remove(old);
            TenantRecord updated = new TenantRecord(old.id(), old.citizenId(), finalUname,
                    dto.fullName().trim(), dto.phone().trim(), dto.gender(), dto.dob(), dto.hometown(),
                    dto.tempResidenceStatus(), old.portalActive());
            tenants.add(updated);
            if (finalUname != null && rawPassword != null && !rawPassword.isBlank()) {
                tenantPasswords.put(finalUname, rawPassword);
            }
            return toTenantDTO(updated);
        }
    }

    @Override
    public List<ContractDTO> getContracts(SessionContext session, Long branchId, ContractStatus status) throws ServiceException {
        requireEmployee(session);
        if (branchId != null) requireBranchScope(session, branchId);
        return contracts.stream()
                .filter(c -> session.canAccessBranch(c.branchId()))
                .filter(c -> branchId == null || c.branchId() == branchId)
                .filter(c -> status == null || c.status() == status)
                .sorted(Comparator.comparingLong(ContractDTO::id).reversed())
                .toList();
    }

    @Override
    public ContractDTO getContractDetail(SessionContext session, long contractId) throws ServiceException {
        ContractDTO c = contracts.stream().filter(x -> x.id() == contractId).findFirst()
                .orElseThrow(() -> new ServiceException(50101, "Không tìm thấy hợp đồng."));
        if (session.isTenant()) {
            if (c.tenantId() != session.getUserId()) {
                throw new ServiceException(50140, "Bạn không có quyền xem hợp đồng của khách khác (T10).");
            }
        } else {
            requireBranchScope(session, c.branchId());
        }
        return c;
    }

    @Override
    public ContractDTO createContract(SessionContext session, CreateContractRequest req) throws ServiceException {
        requireRole(session, Role.MANAGER);
        RoomRecord r = rooms.stream().filter(x -> x.id() == req.roomId()).findFirst()
                .orElseThrow(() -> new ServiceException(50025, "Không tìm thấy phòng."));
        requireBranchScope(session, r.branchId());
        if (r.status() != RoomStatus.AVAILABLE || contracts.stream().anyMatch(c -> c.roomId() == r.id() && c.status() == ContractStatus.ACTIVE)) {
            throw new ServiceException(50026, "Phòng không còn trống (T01).");
        }
        RoomTypeDTO rt = roomTypeById(r.roomTypeId());
        int totalPeople = 1 + (req.memberIds() == null ? 0 : req.memberIds().size());
        if (totalPeople > rt.maxOccupants()) {
            throw new ServiceException(50027, "Số người ở (" + totalPeople + ") vượt sức chứa tối đa của phòng (" + rt.maxOccupants() + ").");
        }
        TenantRecord t = tenants.stream().filter(x -> x.id() == req.tenantId()).findFirst()
                .orElseThrow(() -> new ServiceException(50029, "Chưa có hồ sơ khách đại diện."));
        if (contracts.stream().anyMatch(c -> c.tenantId() == t.id() && c.status() == ContractStatus.ACTIVE)) {
            throw new ServiceException(50030, "Khách thuê đã đứng tên một hợp đồng hiệu lực khác trong chuỗi (T02).");
        }
        if (t.username() == null || t.username().isBlank()) {
            throw new ServiceException(50031, "Cần cấp tài khoản Cổng khách thuê ở UC06 trước khi lập hợp đồng.");
        }
        if (contracts.stream().anyMatch(c -> c.contractNo().equalsIgnoreCase(req.contractNo().trim()))) {
            throw new ServiceException(50032, "Mã hợp đồng đã tồn tại.");
        }
        List<ContractMemberDTO> members = new ArrayList<>();
        if (req.memberIds() != null) {
            for (Long mid : req.memberIds()) {
                TenantRecord m = tenants.stream().filter(x -> x.id() == mid).findFirst().orElse(null);
                if (m != null) members.add(new ContractMemberDTO(m.id(), m.fullName(), m.citizenId(), m.phone(), req.startDate(), null));
            }
        }
        List<ContractServiceDTO> cSvcs = new ArrayList<>();
        if (req.services() != null) {
            for (ServiceSelection sel : req.services()) {
                ServiceDTO s = services.stream().filter(x -> x.id() == sel.serviceId()).findFirst().orElse(null);
                if (s != null) {
                    cSvcs.add(new ContractServiceDTO(s.id(), s.name(), s.unit(), s.defaultPrice(), sel.quantity(),
                            s.calcMethod(), req.startDate(), null));
                }
            }
        }
        ContractDTO created = new ContractDTO(seq.incrementAndGet(), req.contractNo().trim().toUpperCase(),
                r.branchId(), branchById(r.branchId()).name(), r.id(), r.roomCode(), t.id(), t.fullName(), t.phone(),
                req.startDate(), req.endDate(), req.agreedRent(), req.initialElectric(), req.initialWater(),
                req.depositAmount(), BigDecimal.ZERO, null, null, null, ContractStatus.ACTIVE,
                session.getUserId(), members, cSvcs);
        contracts.add(created);
        rooms.remove(r);
        rooms.add(new RoomRecord(r.id(), r.branchId(), r.roomTypeId(), r.roomCode(), r.floorNo(), RoomStatus.OCCUPIED));
        tenants.remove(t);
        tenants.add(new TenantRecord(t.id(), t.citizenId(), t.username(), t.fullName(), t.phone(),
                t.gender(), t.dob(), t.hometown(), t.tempResidenceStatus(), true));
        return created;
    }

    @Override
    public BigDecimal getPendingDepositDeductionFees(SessionContext session, long contractId) {
        return tickets.stream()
                .filter(tk -> Objects.equals(tk.contractId(), contractId) && tk.status() == TicketStatus.RESOLVED
                        && tk.payerType() == PayerType.TENANT && tk.chargedInvoiceId() == null)
                .map(MaintenanceTicketDTO::repairCost)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
    }

    @Override
    public int getUnpaidInvoiceCount(SessionContext session, long contractId) {
        return (int) invoices.stream()
                .filter(i -> i.contractId() == contractId && i.status() != InvoiceStatus.CANCELLED && i.status() != InvoiceStatus.PAID)
                .count();
    }

    @Override
    public int getOpenTicketCount(SessionContext session, long contractId) {
        return (int) tickets.stream()
                .filter(tk -> Objects.equals(tk.contractId(), contractId)
                        && (tk.status() == TicketStatus.PENDING || tk.status() == TicketStatus.IN_PROGRESS))
                .count();
    }

    @Override
    public BigDecimal terminateContract(SessionContext session, TerminateContractRequest req) throws ServiceException {
        requireRole(session, Role.MANAGER);
        ContractDTO c = getContractDetail(session, req.contractId());
        if (c.status() != ContractStatus.ACTIVE) throw new ServiceException(50101, "Hợp đồng không còn hiệu lực.");
        if (req.returnDate().isBefore(c.startDate()) || req.returnDate().isAfter(LocalDate.now())) {
            throw new ServiceException(50102, "Ngày trả phòng không hợp lệ.");
        }
        if (getUnpaidInvoiceCount(session, c.id()) > 0) {
            throw new ServiceException(50103, "Còn hóa đơn chưa thanh toán đủ. Không thể thanh lý (T08).");
        }
        if (getOpenTicketCount(session, c.id()) > 0) {
            throw new ServiceException(50104, "Còn phiếu sự cố đang mở (PENDING/IN_PROGRESS).");
        }
        BigDecimal pendingFees = getPendingDepositDeductionFees(session, c.id());
        if (req.depositDeduction().compareTo(pendingFees) < 0 || req.depositDeduction().compareTo(c.depositAmount()) > 0
                || (req.depositDeduction().signum() > 0 && (req.deductionReason() == null || req.deductionReason().isBlank()))) {
            throw new ServiceException(50105, "Tiền khấu trừ phải >= " + FormatUtil.vnd(pendingFees)
                    + ", không vượt quá tiền cọc và phải có lý do.");
        }
        BigDecimal refund = c.depositAmount().subtract(req.depositDeduction());
        contracts.remove(c);
        contracts.add(new ContractDTO(c.id(), c.contractNo(), c.branchId(), c.branchName(), c.roomId(), c.roomCode(),
                c.tenantId(), c.tenantName(), c.tenantPhone(), c.startDate(), c.endDate(), c.agreedRent(),
                c.initialElectric(), c.initialWater(), c.depositAmount(), req.depositDeduction(),
                req.deductionReason(), refund, LocalDateTime.now(), ContractStatus.TERMINATED,
                c.createdBy(), c.members(), c.services()));
        RoomRecord r = rooms.stream().filter(x -> x.id() == c.roomId()).findFirst().orElse(null);
        if (r != null) {
            rooms.remove(r);
            rooms.add(new RoomRecord(r.id(), r.branchId(), r.roomTypeId(), r.roomCode(), r.floorNo(), RoomStatus.AVAILABLE));
        }
        return refund;
    }

    // =========================================================================
    // METER READINGS & INVOICES & PAYMENTS (UC09-UC11)
    // =========================================================================
    @Override
    public List<MeterReadingDTO> getMeterReadings(SessionContext session, Long branchId, int year, int month) throws ServiceException {
        requireRole(session, Role.MANAGER, Role.STAFF);
        if (branchId != null) requireBranchScope(session, branchId);
        return meterReadings.stream()
                .filter(m -> session.canAccessBranch(m.branchId()))
                .filter(m -> branchId == null || m.branchId() == branchId)
                .filter(m -> m.billingYear() == year && m.billingMonth() == month)
                .sorted(Comparator.comparingLong(MeterReadingDTO::branchId).thenComparing(MeterReadingDTO::roomCode))
                .toList();
    }

    @Override
    public BigDecimal[] getPreviousMeterReading(SessionContext session, long contractId, int year, int month) throws ServiceException {
        ContractDTO c = getContractDetail(session, contractId);
        return meterReadings.stream()
                .filter(m -> m.contractId() == contractId && (m.billingYear() < year || (m.billingYear() == year && m.billingMonth() < month)))
                .max(Comparator.comparingInt(MeterReadingDTO::billingYear).thenComparingInt(MeterReadingDTO::billingMonth))
                .map(m -> new BigDecimal[]{m.elecNew(), m.waterNew()})
                .orElse(new BigDecimal[]{c.initialElectric(), c.initialWater()});
    }

    @Override
    public MeterReadingDTO recordMeterReading(SessionContext session, MeterReadingRequest req) throws ServiceException {
        requireRole(session, Role.MANAGER, Role.STAFF);
        ContractDTO c = getContractDetail(session, req.contractId());
        if (c.status() != ContractStatus.ACTIVE) throw new ServiceException(50101, "Hợp đồng không còn hiệu lực.");
        boolean hasInv = invoices.stream().anyMatch(i -> i.contractId() == c.id()
                && i.billingYear() == req.billingYear() && i.billingMonth() == req.billingMonth()
                && i.status() != InvoiceStatus.CANCELLED);
        if (hasInv) throw new ServiceException(50113, "Kỳ này đã có hóa đơn còn hiệu lực, không được sửa chỉ số.");

        MeterReadingDTO existing = meterReadings.stream()
                .filter(m -> m.contractId() == c.id() && m.billingYear() == req.billingYear() && m.billingMonth() == req.billingMonth())
                .findFirst().orElse(null);
        if (existing != null && !req.edit()) throw new ServiceException(50112, "Kỳ này đã có chỉ số. Hãy chọn chế độ Sửa.");
        if (existing == null && req.edit()) throw new ServiceException(50112, "Không tìm thấy kỳ cần sửa.");

        BigDecimal[] prev = getPreviousMeterReading(session, c.id(), req.billingYear(), req.billingMonth());
        boolean replacing = req.elecReset() != null || req.waterReset() != null
                || (req.elecReplacedUsage() != null && req.elecReplacedUsage().signum() > 0)
                || (req.waterReplacedUsage() != null && req.waterReplacedUsage().signum() > 0);
        if (replacing && (req.note() == null || req.note().isBlank())) {
            throw new ServiceException(50114, "Thay đồng hồ bắt buộc phải nhập ghi chú (BR06).");
        }
        BigDecimal eOld = req.elecReset() != null ? req.elecReset() : prev[0];
        BigDecimal wOld = req.waterReset() != null ? req.waterReset() : prev[1];
        if (req.elecNew().compareTo(eOld) < 0 || req.waterNew().compareTo(wOld) < 0) {
            throw new ServiceException(50115, "Chỉ số mới nhỏ hơn chỉ số đầu kỳ (T03).");
        }
        RoomRecord r = rooms.stream().filter(x -> x.id() == c.roomId()).findFirst().orElseThrow();
        if (existing != null) meterReadings.remove(existing);
        MeterReadingDTO saved = new MeterReadingDTO(existing != null ? existing.id() : seq.incrementAndGet(),
                c.id(), c.contractNo(), c.branchId(), c.branchName(), c.roomCode(), r.floorNo(),
                c.tenantName(), req.billingYear(), req.billingMonth(),
                eOld, req.elecNew(), req.elecReplacedUsage() == null ? BigDecimal.ZERO : req.elecReplacedUsage(),
                wOld, req.waterNew(), req.waterReplacedUsage() == null ? BigDecimal.ZERO : req.waterReplacedUsage(),
                req.note(), LocalDateTime.now(), session.getFullName(), false);
        meterReadings.add(saved);
        return saved;
    }

    @Override
    public List<InvoiceDTO> getInvoices(SessionContext session, Long branchId, Integer year, Integer month, InvoiceStatus status) throws ServiceException {
        requireEmployee(session);
        if (branchId != null) requireBranchScope(session, branchId);
        return invoices.stream()
                .filter(i -> session.canAccessBranch(i.branchId()))
                .filter(i -> branchId == null || i.branchId() == branchId)
                .filter(i -> year == null || i.billingYear() == year)
                .filter(i -> month == null || i.billingMonth() == month)
                .filter(i -> status == null || i.status() == status)
                .sorted(Comparator.comparingInt(InvoiceDTO::billingYear).reversed()
                        .thenComparing(Comparator.comparingInt(InvoiceDTO::billingMonth).reversed())
                        .thenComparing(InvoiceDTO::roomCode))
                .toList();
    }

    @Override
    public InvoiceDTO getInvoiceDetail(SessionContext session, long invoiceId) throws ServiceException {
        InvoiceDTO inv = invoices.stream().filter(i -> i.id() == invoiceId).findFirst()
                .orElseThrow(() -> new ServiceException(50130, "Không tìm thấy hóa đơn."));
        if (session.isTenant()) {
            ContractDTO c = contracts.stream().filter(x -> x.id() == inv.contractId()).findFirst().orElse(null);
            if (c == null || c.tenantId() != session.getUserId()) {
                throw new ServiceException(229, "Bạn không có quyền xem hóa đơn của phòng khác (T10).");
            }
        } else {
            requireBranchScope(session, inv.branchId());
        }
        return inv;
    }

    @Override
    public InvoiceDTO generateMonthlyInvoice(SessionContext session, long contractId, LocalDate from, LocalDate to) throws ServiceException {
        requireRole(session, Role.MANAGER);
        ContractDTO c = getContractDetail(session, contractId);
        if (c.status() != ContractStatus.ACTIVE) throw new ServiceException(50101, "Hợp đồng không còn hiệu lực.");
        if (from.isBefore(c.startDate()) || to.isBefore(from) || from.getMonthValue() != to.getMonthValue() || from.getYear() != to.getYear()) {
            throw new ServiceException(50120, "Kỳ tính tiền phải nằm trong một tháng dương lịch và không trước ngày nhận phòng.");
        }
        int y = from.getYear(), m = from.getMonthValue();
        if (invoices.stream().anyMatch(i -> i.contractId() == c.id() && i.billingYear() == y && i.billingMonth() == m && i.status() != InvoiceStatus.CANCELLED)) {
            throw new ServiceException(50121, "Đã chốt hóa đơn tháng " + FormatUtil.period(m, y) + " cho hợp đồng này (T05).");
        }
        MeterReadingDTO mr = meterReadings.stream()
                .filter(x -> x.contractId() == c.id() && x.billingYear() == y && x.billingMonth() == m)
                .findFirst().orElseThrow(() -> new ServiceException(50122, "Chưa ghi chỉ số điện nước kỳ " + FormatUtil.period(m, y) + "."));

        BigDecimal ePrice = getActiveUtilityRate(c.branchId(), UtilityType.ELECTRIC);
        BigDecimal wPrice = getActiveUtilityRate(c.branchId(), UtilityType.WATER);
        BigDecimal rentAmt = FormatUtil.calculateProratedRent(c.agreedRent(), from, to);
        BigDecimal eQty = mr.elecUsage();
        BigDecimal wQty = mr.waterUsage();
        BigDecimal eAmt = eQty.multiply(ePrice).setScale(0, RoundingMode.HALF_UP);
        BigDecimal wAmt = wQty.multiply(wPrice).setScale(0, RoundingMode.HALF_UP);

        List<InvoiceLineDTO> lines = new ArrayList<>();
        int ln = 1;
        lines.add(new InvoiceLineDTO(ln++, "RENT", "Tiền phòng (" + FormatUtil.date(from) + " – " + FormatUtil.date(to) + ")", BigDecimal.ONE, rentAmt, rentAmt));
        lines.add(new InvoiceLineDTO(ln++, "ELECTRIC", "Điện tiêu thụ (" + FormatUtil.number(eQty) + " kWh)", eQty, ePrice, eAmt));
        lines.add(new InvoiceLineDTO(ln++, "WATER", "Nước tiêu thụ (" + FormatUtil.number(wQty) + " m³)", wQty, wPrice, wAmt));
        for (ContractServiceDTO cs : c.services()) {
            BigDecimal amt = cs.unitPrice().multiply(BigDecimal.valueOf(cs.quantity()));
            lines.add(new InvoiceLineDTO(ln++, "SERVICE", cs.serviceName(), BigDecimal.valueOf(cs.quantity()), cs.unitPrice(), amt));
        }
        long invId = seq.incrementAndGet();
        List<MaintenanceTicketDTO> repairsToAttach = tickets.stream()
                .filter(tk -> Objects.equals(tk.contractId(), c.id()) && tk.status() == TicketStatus.RESOLVED
                        && tk.payerType() == PayerType.TENANT && tk.chargeMethod() == ChargeMethod.INVOICE
                        && tk.chargedInvoiceId() == null && tk.repairCost().signum() > 0)
                .toList();
        for (MaintenanceTicketDTO tk : repairsToAttach) {
            lines.add(new InvoiceLineDTO(ln++, "REPAIR", "Sự cố " + tk.ticketNo() + " - " + tk.title(), BigDecimal.ONE, tk.repairCost(), tk.repairCost()));
            tickets.remove(tk);
            tickets.add(new MaintenanceTicketDTO(tk.id(), tk.ticketNo(), tk.branchId(), tk.branchName(), tk.roomId(), tk.roomCode(),
                    tk.contractId(), tk.tenantName(), tk.reportedByType(), tk.handledById(), tk.handledByName(),
                    tk.category(), tk.title(), tk.description(), tk.repairCost(), tk.payerType(), tk.chargeMethod(),
                    invId, tk.status(), tk.reportedAt(), tk.resolvedAt()));
        }
        BigDecimal total = lines.stream().map(InvoiceLineDTO::lineAmount).reduce(BigDecimal.ZERO, BigDecimal::add);
        InvoiceDTO created = new InvoiceDTO(invId, String.format("INV-%d%02d-%04d", y, m, invId), c.id(), c.contractNo(),
                c.branchId(), c.branchName(), c.roomCode(), c.tenantName(), y, m, from, to,
                total, BigDecimal.ZERO, InvoiceStatus.UNPAID, LocalDateTime.now(), LocalDate.now().plusDays(5),
                lines, new ArrayList<>());
        invoices.add(created);
        // danh dau meter reading da co hoa don
        meterReadings.remove(mr);
        meterReadings.add(new MeterReadingDTO(mr.id(), mr.contractId(), mr.contractNo(), mr.branchId(), mr.branchName(),
                mr.roomCode(), mr.floorNo(), mr.tenantName(), mr.billingYear(), mr.billingMonth(),
                mr.elecOld(), mr.elecNew(), mr.elecReplacedUsage(), mr.waterOld(), mr.waterNew(), mr.waterReplacedUsage(),
                mr.note(), mr.recordedAt(), mr.recordedByName(), true));
        return created;
    }

    @Override
    public void cancelInvoice(SessionContext session, long invoiceId, String reason) throws ServiceException {
        requireRole(session, Role.MANAGER);
        InvoiceDTO inv = getInvoiceDetail(session, invoiceId);
        if (inv.status() != InvoiceStatus.UNPAID || inv.paidAmount().signum() > 0 || !inv.payments().isEmpty()) {
            throw new ServiceException(50160, "Chỉ được hủy hóa đơn chưa thu tiền.");
        }
        invoices.remove(inv);
        invoices.add(new InvoiceDTO(inv.id(), inv.invoiceNo(), inv.contractId(), inv.contractNo(), inv.branchId(),
                inv.branchName(), inv.roomCode(), inv.tenantName(), inv.billingYear(), inv.billingMonth(),
                inv.periodFrom(), inv.periodTo(), inv.totalAmount(), inv.paidAmount(), InvoiceStatus.CANCELLED,
                inv.issuedAt(), inv.dueDate(), inv.lines(), inv.payments()));
        // Go lien ket phu thu su co
        tickets.replaceAll(tk -> Objects.equals(tk.chargedInvoiceId(), invoiceId)
                ? new MaintenanceTicketDTO(tk.id(), tk.ticketNo(), tk.branchId(), tk.branchName(), tk.roomId(), tk.roomCode(),
                        tk.contractId(), tk.tenantName(), tk.reportedByType(), tk.handledById(), tk.handledByName(),
                        tk.category(), tk.title(), tk.description(), tk.repairCost(), tk.payerType(), tk.chargeMethod(),
                        null, tk.status(), tk.reportedAt(), tk.resolvedAt())
                : tk);
        // Cho phep sua lai chi so
        meterReadings.replaceAll(mr -> (mr.contractId() == inv.contractId() && mr.billingYear() == inv.billingYear() && mr.billingMonth() == inv.billingMonth())
                ? new MeterReadingDTO(mr.id(), mr.contractId(), mr.contractNo(), mr.branchId(), mr.branchName(),
                        mr.roomCode(), mr.floorNo(), mr.tenantName(), mr.billingYear(), mr.billingMonth(),
                        mr.elecOld(), mr.elecNew(), mr.elecReplacedUsage(), mr.waterOld(), mr.waterNew(), mr.waterReplacedUsage(),
                        mr.note(), mr.recordedAt(), mr.recordedByName(), false)
                : mr);
    }

    @Override
    public PaymentDTO recordPayment(SessionContext session, long invoiceId, BigDecimal amount, PaymentMethod method, String note) throws ServiceException {
        requireRole(session, Role.MANAGER, Role.STAFF);
        InvoiceDTO inv = getInvoiceDetail(session, invoiceId);
        if (inv.status() == InvoiceStatus.PAID || inv.status() == InvoiceStatus.CANCELLED) {
            throw new ServiceException(50131, "Hóa đơn đã thu đủ hoặc đã hủy.");
        }
        if (amount == null || amount.signum() <= 0 || amount.compareTo(inv.remainingDebt()) > 0) {
            throw new ServiceException(50132, "Tiền thu phải dương và không vượt dư nợ còn lại (T07).");
        }
        long pid = seq.incrementAndGet();
        PaymentDTO p = new PaymentDTO(pid, String.format("PT-%d", pid), inv.id(), inv.invoiceNo(),
                amount, method, LocalDateTime.now(), session.getFullName(), note);
        List<PaymentDTO> newPays = new ArrayList<>(inv.payments());
        newPays.add(p);
        BigDecimal newPaid = inv.paidAmount().add(amount);
        InvoiceStatus newSt = newPaid.compareTo(inv.totalAmount()) == 0 ? InvoiceStatus.PAID : InvoiceStatus.PARTIALLY_PAID;
        invoices.remove(inv);
        invoices.add(new InvoiceDTO(inv.id(), inv.invoiceNo(), inv.contractId(), inv.contractNo(), inv.branchId(),
                inv.branchName(), inv.roomCode(), inv.tenantName(), inv.billingYear(), inv.billingMonth(),
                inv.periodFrom(), inv.periodTo(), inv.totalAmount(), newPaid, newSt,
                inv.issuedAt(), inv.dueDate(), inv.lines(), newPays));
        return p;
    }

    // =========================================================================
    // TICKETS & REPORTS (UC14-UC15)
    // =========================================================================
    @Override
    public List<MaintenanceTicketDTO> getTickets(SessionContext session, Long branchId, TicketStatus status) throws ServiceException {
        requireEmployee(session);
        if (branchId != null) requireBranchScope(session, branchId);
        return tickets.stream()
                .filter(tk -> session.canAccessBranch(tk.branchId()))
                .filter(tk -> branchId == null || tk.branchId() == branchId)
                .filter(tk -> status == null || tk.status() == status)
                .sorted(Comparator.comparingLong(MaintenanceTicketDTO::id).reversed())
                .toList();
    }

    @Override
    public MaintenanceTicketDTO processTicket(SessionContext session, TicketProcessRequest req) throws ServiceException {
        requireRole(session, Role.MANAGER, Role.STAFF);
        if ("CREATE".equalsIgnoreCase(req.action())) {
            RoomRecord r = rooms.stream().filter(x -> x.id() == req.roomId()).findFirst()
                    .orElseThrow(() -> new ServiceException("Không tìm thấy phòng."));
            requireBranchScope(session, r.branchId());
            if (req.category() == null || req.category().isBlank() || req.title() == null || req.title().isBlank()) {
                throw new ServiceException(50141, "Cần nhập loại và tiêu đề sự cố.");
            }
            ContractDTO active = contracts.stream().filter(c -> c.roomId() == r.id() && c.status() == ContractStatus.ACTIVE).findFirst().orElse(null);
            long id = seq.incrementAndGet();
            MaintenanceTicketDTO created = new MaintenanceTicketDTO(id, "SC-" + id, r.branchId(), branchById(r.branchId()).name(),
                    r.id(), r.roomCode(), active != null ? active.id() : null, active != null ? active.tenantName() : null,
                    ReportedByType.STAFF, null, null, req.category().trim(), req.title().trim(), req.description(),
                    BigDecimal.ZERO, PayerType.OWNER, null, null, TicketStatus.PENDING, LocalDateTime.now(), null);
            tickets.add(created);
            return created;
        }
        MaintenanceTicketDTO tk = tickets.stream().filter(x -> Objects.equals(x.id(), req.ticketId())).findFirst()
                .orElseThrow(() -> new ServiceException("Không tìm thấy phiếu sự cố."));
        requireBranchScope(session, tk.branchId());
        if ("ACCEPT".equalsIgnoreCase(req.action())) {
            if (tk.status() != TicketStatus.PENDING) throw new ServiceException(50152, "Phiếu không còn ở trạng thái chờ tiếp nhận.");
            tickets.remove(tk);
            MaintenanceTicketDTO upd = new MaintenanceTicketDTO(tk.id(), tk.ticketNo(), tk.branchId(), tk.branchName(),
                    tk.roomId(), tk.roomCode(), tk.contractId(), tk.tenantName(), tk.reportedByType(),
                    session.getUserId(), session.getFullName(), tk.category(), tk.title(), tk.description(),
                    tk.repairCost(), tk.payerType(), tk.chargeMethod(), tk.chargedInvoiceId(),
                    TicketStatus.IN_PROGRESS, tk.reportedAt(), null);
            tickets.add(upd);
            return upd;
        } else if ("RESOLVE".equalsIgnoreCase(req.action())) {
            if (tk.status() != TicketStatus.IN_PROGRESS) throw new ServiceException(50155, "Chỉ hoàn tất phiếu đang xử lý.");
            BigDecimal cost = req.repairCost() == null ? BigDecimal.ZERO : req.repairCost();
            if (cost.signum() < 0) throw new ServiceException(50153, "Chi phí sửa chữa không được âm.");
            if (req.payerType() == PayerType.TENANT && (tk.contractId() == null || (cost.signum() > 0 && req.chargeMethod() == null))) {
                throw new ServiceException(50154, "Khách chịu phí cần có hợp đồng hiệu lực và chọn cách thu (Hóa đơn / Trừ cọc).");
            }
            ChargeMethod cm = (req.payerType() == PayerType.OWNER || cost.signum() == 0) ? null : req.chargeMethod();
            tickets.remove(tk);
            MaintenanceTicketDTO upd = new MaintenanceTicketDTO(tk.id(), tk.ticketNo(), tk.branchId(), tk.branchName(),
                    tk.roomId(), tk.roomCode(), tk.contractId(), tk.tenantName(), tk.reportedByType(),
                    tk.handledById(), tk.handledByName(), tk.category(), tk.title(), tk.description(),
                    cost, req.payerType(), cm, tk.chargedInvoiceId(),
                    TicketStatus.RESOLVED, tk.reportedAt(), LocalDateTime.now());
            tickets.add(upd);
            return upd;
        }
        throw new ServiceException(50150, "Thao tác không hợp lệ.");
    }

    @Override
    public DashboardSummaryDTO getDashboardSummary(SessionContext session, Long branchId) throws ServiceException {
        requireEmployee(session);
        if (branchId != null) requireBranchScope(session, branchId);
        List<BranchDTO> visibleBranches = branches.stream()
                .filter(b -> session.canAccessBranch(b.id()))
                .filter(b -> branchId == null || b.id() == branchId).toList();
        List<RoomRecord> visRooms = rooms.stream()
                .filter(r -> session.canAccessBranch(r.branchId()))
                .filter(r -> branchId == null || r.branchId() == branchId).toList();
        int occ = (int) visRooms.stream().filter(r -> r.status() == RoomStatus.OCCUPIED).count();
        int avail = (int) visRooms.stream().filter(r -> r.status() == RoomStatus.AVAILABLE).count();
        int maint = (int) visRooms.stream().filter(r -> r.status() == RoomStatus.MAINTENANCE).count();

        List<InvoiceDTO> visInv11 = invoices.stream()
                .filter(i -> session.canAccessBranch(i.branchId()))
                .filter(i -> branchId == null || i.branchId() == branchId)
                .filter(i -> i.status() != InvoiceStatus.CANCELLED && i.billingYear() == 2026 && i.billingMonth() == 11).toList();
        BigDecimal billed = visInv11.stream().map(InvoiceDTO::totalAmount).reduce(BigDecimal.ZERO, BigDecimal::add);
        BigDecimal collected = visInv11.stream().map(InvoiceDTO::paidAmount).reduce(BigDecimal.ZERO, BigDecimal::add);

        List<OverdueReportRow> overdueRows = buildOverdue(session, branchId);
        BigDecimal overdueDebt = overdueRows.stream().map(OverdueReportRow::remainingDebt).reduce(BigDecimal.ZERO, BigDecimal::add);

        BigDecimal depositHeld = contracts.stream()
                .filter(c -> session.canAccessBranch(c.branchId()) && (branchId == null || c.branchId() == branchId) && c.status() == ContractStatus.ACTIVE)
                .map(ContractDTO::depositAmount).reduce(BigDecimal.ZERO, BigDecimal::add);

        int openTk = (int) tickets.stream()
                .filter(tk -> session.canAccessBranch(tk.branchId()) && (branchId == null || tk.branchId() == branchId)
                        && (tk.status() == TicketStatus.PENDING || tk.status() == TicketStatus.IN_PROGRESS))
                .count();

        List<BranchOccupancyDTO> bos = visibleBranches.stream().map(b -> {
            List<RoomRecord> br = rooms.stream().filter(r -> r.branchId() == b.id()).toList();
            return new BranchOccupancyDTO(b.id(), b.name(), br.size(),
                    (int) br.stream().filter(r -> r.status() == RoomStatus.OCCUPIED).count(),
                    (int) br.stream().filter(r -> r.status() == RoomStatus.AVAILABLE).count(),
                    (int) br.stream().filter(r -> r.status() == RoomStatus.MAINTENANCE).count());
        }).toList();

        return new DashboardSummaryDTO(visibleBranches.size(), visRooms.size(), occ, avail, maint,
                billed, collected, overdueDebt, overdueRows.size(), depositHeld, openTk, bos);
    }

    private List<OverdueReportRow> buildOverdue(SessionContext session, Long branchId) {
        LocalDate today = LocalDate.now();
        return invoices.stream()
                .filter(i -> session.canAccessBranch(i.branchId()) && (branchId == null || i.branchId() == branchId))
                .filter(i -> (i.status() == InvoiceStatus.UNPAID || i.status() == InvoiceStatus.PARTIALLY_PAID)
                        && i.dueDate().isBefore(today) && i.remainingDebt().signum() > 0)
                .map(i -> {
                    ContractDTO c = contracts.stream().filter(x -> x.id() == i.contractId()).findFirst().orElse(null);
                    return new OverdueReportRow(i.branchId(), i.branchName(), i.roomCode(), i.tenantName(),
                            c != null ? c.tenantPhone() : "—", i.contractNo(), i.invoiceNo(),
                            i.billingMonth(), i.billingYear(), i.totalAmount(), i.paidAmount(),
                            i.remainingDebt(), i.dueDate(), ChronoUnit.DAYS.between(i.dueDate(), today), i.status());
                })
                .sorted(Comparator.comparingLong(OverdueReportRow::overdueDays).reversed())
                .toList();
    }

    @Override
    public List<RevenueReportRow> getRevenueReport(SessionContext session, Long branchId, int year) throws ServiceException {
        requireRole(session, Role.ADMIN, Role.MANAGER);
        if (branchId != null) requireBranchScope(session, branchId);
        Map<String, BigDecimal[]> agg = new TreeMap<>();
        for (InvoiceDTO i : invoices) {
            if (i.status() == InvoiceStatus.CANCELLED || i.billingYear() != year) continue;
            if (!session.canAccessBranch(i.branchId()) || (branchId != null && i.branchId() != branchId)) continue;
            String key = i.branchId() + "|" + i.billingMonth();
            BigDecimal[] vals = agg.computeIfAbsent(key, k -> new BigDecimal[]{BigDecimal.ZERO, BigDecimal.ZERO});
            vals[0] = vals[0].add(i.totalAmount());
            vals[1] = vals[1].add(i.paidAmount());
        }
        List<RevenueReportRow> res = new ArrayList<>();
        for (var e : agg.entrySet()) {
            String[] p = e.getKey().split("\\|");
            long bid = Long.parseLong(p[0]);
            int m = Integer.parseInt(p[1]);
            res.add(new RevenueReportRow(bid, branchById(bid).name(), year, m, e.getValue()[0], e.getValue()[1]));
        }
        return res;
    }

    @Override
    public List<OverdueReportRow> getOverdueInvoices(SessionContext session, Long branchId) throws ServiceException {
        requireRole(session, Role.ADMIN, Role.MANAGER);
        if (branchId != null) requireBranchScope(session, branchId);
        return buildOverdue(session, branchId);
    }

    @Override
    public List<DepositReportRow> getDepositSummary(SessionContext session, Long branchId) throws ServiceException {
        requireRole(session, Role.ADMIN, Role.MANAGER);
        if (branchId != null) requireBranchScope(session, branchId);
        return branches.stream()
                .filter(b -> session.canAccessBranch(b.id()) && (branchId == null || b.id() == branchId))
                .map(b -> {
                    List<ContractDTO> bc = contracts.stream().filter(c -> c.branchId() == b.id()).toList();
                    BigDecimal rec = bc.stream().map(ContractDTO::depositAmount).reduce(BigDecimal.ZERO, BigDecimal::add);
                    BigDecimal held = bc.stream().filter(c -> c.status() == ContractStatus.ACTIVE).map(ContractDTO::depositAmount).reduce(BigDecimal.ZERO, BigDecimal::add);
                    BigDecimal ded = bc.stream().filter(c -> c.status() == ContractStatus.TERMINATED).map(ContractDTO::depositDeduction).reduce(BigDecimal.ZERO, BigDecimal::add);
                    BigDecimal ref = bc.stream().filter(c -> c.status() == ContractStatus.TERMINATED).map(c -> c.refundAmount() == null ? BigDecimal.ZERO : c.refundAmount()).reduce(BigDecimal.ZERO, BigDecimal::add);
                    return new DepositReportRow(b.id(), b.name(), bc.size(),
                            (int) bc.stream().filter(c -> c.status() == ContractStatus.ACTIVE).count(),
                            rec, held, ded, ref);
                }).toList();
    }

    @Override
    public List<UtilityTopRow> getUtilityTop10(SessionContext session, Long branchId, int year, int month) throws ServiceException {
        requireRole(session, Role.ADMIN, Role.MANAGER);
        if (branchId != null) requireBranchScope(session, branchId);
        List<MeterReadingDTO> list = meterReadings.stream()
                .filter(m -> session.canAccessBranch(m.branchId()) && (branchId == null || m.branchId() == branchId))
                .filter(m -> m.billingYear() == year && m.billingMonth() == month).toList();
        List<UtilityTopRow> rows = new ArrayList<>();
        List<MeterReadingDTO> topE = list.stream().sorted(Comparator.comparing(MeterReadingDTO::elecUsage).reversed()).limit(10).toList();
        int r = 1;
        for (MeterReadingDTO m : topE) rows.add(new UtilityTopRow(m.branchId(), m.branchName(), m.roomCode(), "Điện", "kWh", m.elecUsage(), r++));
        List<MeterReadingDTO> topW = list.stream().sorted(Comparator.comparing(MeterReadingDTO::waterUsage).reversed()).limit(10).toList();
        r = 1;
        for (MeterReadingDTO m : topW) rows.add(new UtilityTopRow(m.branchId(), m.branchName(), m.roomCode(), "Nước", "m³", m.waterUsage(), r++));
        return rows;
    }

    @Override
    public List<MaintenanceCostRow> getMaintenanceCostReport(SessionContext session, Long branchId, LocalDate from, LocalDate until) throws ServiceException {
        requireRole(session, Role.ADMIN, Role.MANAGER);
        if (branchId != null) requireBranchScope(session, branchId);
        Map<String, List<MaintenanceTicketDTO>> grouped = tickets.stream()
                .filter(tk -> tk.status() == TicketStatus.RESOLVED && tk.resolvedAt() != null)
                .filter(tk -> session.canAccessBranch(tk.branchId()) && (branchId == null || tk.branchId() == branchId))
                .collect(Collectors.groupingBy(MaintenanceTicketDTO::category, TreeMap::new, Collectors.toList()));
        List<MaintenanceCostRow> res = new ArrayList<>();
        int sumCnt = 0; BigDecimal sumOwner = BigDecimal.ZERO, sumTenant = BigDecimal.ZERO;
        for (var e : grouped.entrySet()) {
            BigDecimal ow = e.getValue().stream().filter(t -> t.payerType() == PayerType.OWNER).map(MaintenanceTicketDTO::repairCost).reduce(BigDecimal.ZERO, BigDecimal::add);
            BigDecimal te = e.getValue().stream().filter(t -> t.payerType() == PayerType.TENANT).map(MaintenanceTicketDTO::repairCost).reduce(BigDecimal.ZERO, BigDecimal::add);
            res.add(new MaintenanceCostRow(e.getKey(), e.getValue().size(), ow, te, ow.add(te), false));
            sumCnt += e.getValue().size(); sumOwner = sumOwner.add(ow); sumTenant = sumTenant.add(te);
        }
        if (!res.isEmpty()) res.add(new MaintenanceCostRow("Tổng cộng", sumCnt, sumOwner, sumTenant, sumOwner.add(sumTenant), true));
        return res;
    }

    @Override
    public List<ProfitReportRow> getProfitReport(SessionContext session, Long branchId, int year) throws ServiceException {
        requireRole(session, Role.ADMIN, Role.MANAGER);
        List<RevenueReportRow> rev = getRevenueReport(session, branchId, year);
        List<ProfitReportRow> out = new ArrayList<>();
        for (RevenueReportRow r : rev) {
            BigDecimal repair = tickets.stream()
                    .filter(tk -> tk.status() == TicketStatus.RESOLVED && tk.resolvedAt() != null
                            && tk.branchId() == r.branchId() && tk.resolvedAt().getYear() == year
                            && tk.resolvedAt().getMonthValue() == r.month())
                    .map(MaintenanceTicketDTO::repairCost).reduce(BigDecimal.ZERO, BigDecimal::add);
            out.add(new ProfitReportRow(r.branchId(), r.branchName(), year, r.month(), r.totalBilled(), r.totalCollected(), repair));
        }
        return out;
    }

    // =========================================================================
    // TENANT PORTAL (A04 / UC12-UC13)
    // =========================================================================
    @Override
    public List<ContractDTO> getMyContracts(SessionContext session) throws ServiceException {
        requireRole(session, Role.TENANT);
        return contracts.stream().filter(c -> c.tenantId() == session.getUserId()).toList();
    }

    @Override
    public List<MeterReadingDTO> getMyMeterReadings(SessionContext session) throws ServiceException {
        requireRole(session, Role.TENANT);
        Set<Long> myCids = getMyContracts(session).stream().map(ContractDTO::id).collect(Collectors.toSet());
        return meterReadings.stream().filter(m -> myCids.contains(m.contractId()))
                .sorted(Comparator.comparingInt(MeterReadingDTO::billingYear).reversed()
                        .thenComparing(Comparator.comparingInt(MeterReadingDTO::billingMonth).reversed()))
                .toList();
    }

    @Override
    public List<InvoiceDTO> getMyInvoices(SessionContext session) throws ServiceException {
        requireRole(session, Role.TENANT);
        Set<Long> myCids = getMyContracts(session).stream().map(ContractDTO::id).collect(Collectors.toSet());
        return invoices.stream().filter(i -> myCids.contains(i.contractId()))
                .sorted(Comparator.comparingInt(InvoiceDTO::billingYear).reversed()
                        .thenComparing(Comparator.comparingInt(InvoiceDTO::billingMonth).reversed()))
                .toList();
    }

    @Override
    public List<MaintenanceTicketDTO> getMyTickets(SessionContext session) throws ServiceException {
        requireRole(session, Role.TENANT);
        Set<Long> myCids = getMyContracts(session).stream().map(ContractDTO::id).collect(Collectors.toSet());
        return tickets.stream().filter(tk -> tk.contractId() != null && myCids.contains(tk.contractId()))
                .sorted(Comparator.comparingLong(MaintenanceTicketDTO::id).reversed())
                .toList();
    }

    @Override
    public MaintenanceTicketDTO createTenantTicket(SessionContext session, long contractId, String category,
                                                   String title, String description) throws ServiceException {
        requireRole(session, Role.TENANT);
        ContractDTO c = getContractDetail(session, contractId);
        if (c.status() != ContractStatus.ACTIVE) throw new ServiceException(50101, "Chỉ gửi sự cố cho hợp đồng đang hiệu lực.");
        if (category == null || category.isBlank() || title == null || title.isBlank()) {
            throw new ServiceException(50141, "Vui lòng nhập loại và tiêu đề sự cố.");
        }
        long id = seq.incrementAndGet();
        MaintenanceTicketDTO tk = new MaintenanceTicketDTO(id, "SC-" + id, c.branchId(), c.branchName(),
                c.roomId(), c.roomCode(), c.id(), c.tenantName(), ReportedByType.TENANT, null, null,
                category.trim(), title.trim(), description, BigDecimal.ZERO, PayerType.OWNER, null, null,
                TicketStatus.PENDING, LocalDateTime.now(), null);
        tickets.add(tk);
        return tk;
    }

    @Override
    public void cancelTenantTicket(SessionContext session, long ticketId) throws ServiceException {
        requireRole(session, Role.TENANT);
        MaintenanceTicketDTO tk = tickets.stream().filter(x -> x.id() == ticketId).findFirst()
                .orElseThrow(() -> new ServiceException("Không tìm thấy phiếu sự cố."));
        ContractDTO c = getContractDetail(session, tk.contractId());
        if (c.tenantId() != session.getUserId()) throw new ServiceException(50140, "Không có quyền trên phiếu này.");
        if (tk.status() != TicketStatus.PENDING) {
            throw new ServiceException(50142, "Chỉ được hủy phiếu đang ở trạng thái Chờ tiếp nhận (T11).");
        }
        tickets.remove(tk);
        tickets.add(new MaintenanceTicketDTO(tk.id(), tk.ticketNo(), tk.branchId(), tk.branchName(), tk.roomId(), tk.roomCode(),
                tk.contractId(), tk.tenantName(), tk.reportedByType(), tk.handledById(), tk.handledByName(),
                tk.category(), tk.title(), tk.description(), tk.repairCost(), tk.payerType(), tk.chargeMethod(),
                tk.chargedInvoiceId(), TicketStatus.CANCELLED, tk.reportedAt(), null));
    }
}
