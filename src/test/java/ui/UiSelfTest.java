package ui;

import ui.components.FormatUtil;
import ui.components.ValidationUtil;
import ui.contract.Models.*;
import ui.contract.ServiceException;
import ui.contract.SessionContext;
import ui.mock.MockBackendAdapter;
import ui.navigation.Route;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

/**
 * Bo kiem thu tu dong khong can dependency JUnit ngoai (chay duoc 100% offline):
 * - Kiem tra cong thuc tien phong thang le (vi du vang 1.866.667 d)
 * - Kiem tra validation phia UI (T03, BR02, BR04, BR09)
 * - Kiem tra RBAC routing cho 04 tac nhan A01-A04
 * - Kiem tra nghiep vu MockBackendAdapter bam sat T02, T03, T04, T05, T06, T07, T08, T09, T10, T11
 */
public class UiSelfTest {
    private static int passed = 0;

    private static void check(boolean cond, String name) {
        if (!cond) throw new AssertionError("FAIL: " + name);
        passed++;
        System.out.println("PASS | " + name);
    }

    private static void expectError(int code, ThrowingRunnable r, String name) {
        try {
            r.run();
            throw new AssertionError("FAIL (expected error " + code + "): " + name);
        } catch (ServiceException ex) {
            if (ex.getErrorCode() != code) {
                throw new AssertionError("FAIL (expected " + code + ", got " + ex.getErrorCode() + "): " + name + " -> " + ex.getMessage());
            }
            passed++;
            System.out.println("PASS | " + name + " [code=" + code + "]");
        }
    }

    @FunctionalInterface
    interface ThrowingRunnable { void run() throws ServiceException; }

    public static void main(String[] args) throws Exception {
        // 1. Cong thuc tien phong thang le (vi du de cuong)
        BigDecimal prorated = FormatUtil.calculateProratedRent(
                new BigDecimal("3500000"), LocalDate.of(2026, 11, 15), LocalDate.of(2026, 11, 30));
        check(prorated.compareTo(new BigDecimal("1866667")) == 0, "Tinh tien phong thang le 15-30/11 = 1.866.667 d");

        // 2. Validation phia UI
        check(ValidationUtil.isValidCitizenId("001202000001"), "CCCD 12 chu so hop le");
        check(!ValidationUtil.isValidCitizenId("12345"), "CCCD thieu so bi chan");
        check(ValidationUtil.validateMeterReading(new BigDecimal("1250"), new BigDecimal("1240"), "điện") != null, "UI chan chi so dien giam (T03)");
        check(ValidationUtil.validatePaymentAmount(new BigDecimal("1406001"), new BigDecimal("1406000")) != null, "UI chan thu vuot no (T07)");
        check(ValidationUtil.validateContractDates(LocalDate.of(2026, 11, 10), LocalDate.of(2026, 11, 5), LocalDate.of(2026, 12, 21)) != null, "UI chan ngay ket thuc <= ngay bat dau (BR04)");

        // 3. RBAC Route guard
        check(Route.BRANCHES.isAllowedFor(Role.ADMIN), "A01 duoc vao Co so");
        check(!Route.BRANCHES.isAllowedFor(Role.MANAGER), "A02 khong duoc vao Co so");
        check(!Route.METER_READINGS.isAllowedFor(Role.ADMIN), "A01 khong ghi chi so dien nuoc truc tiep");
        check(Route.TENANT_TICKETS.isAllowedFor(Role.TENANT), "A04 duoc vao Yeu cau sua chua");
        check(!Route.INVOICES.isAllowedFor(Role.TENANT), "A04 bi chan khoi man hinh Thu tien quan tri");

        // 4. MockBackendAdapter End-to-End (A01-A04 & T02-T11)
        MockBackendAdapter gw = new MockBackendAdapter();
        SessionContext admin = gw.loginStaff("admin", "123456");
        SessionContext ql1 = gw.loginStaff("ql_caugiay", "123456");
        SessionContext nv1 = gw.loginStaff("nv_caugiay", "123456");
        SessionContext tenant = gw.loginTenant("khach_p201", "123456");

        check(gw.getBranches(admin).size() == 3, "ADMIN xem duoc 3 co so");
        check(gw.getBranches(ql1).size() == 1, "MANAGER CS1 chi xem duoc 1 co so");

        // T09: Quan ly CS1 bi chan truy cap hop dong CS2
        List<ContractDTO> allC = gw.getContracts(admin, 2L, ContractStatus.ACTIVE);
        expectError(50100, () -> gw.getContractDetail(ql1, allC.get(0).id()), "T09: QL Cau Giay bi chan xem HD Ha Dong");

        // T10: Khach thue bi chan chot hoa don / thu tien
        expectError(229, () -> gw.generateMonthlyInvoice(tenant, 1L, LocalDate.of(2026, 12, 1), LocalDate.of(2026, 12, 31)), "T10: Khach thue bi chan chot hoa don");
        expectError(229, () -> gw.recordPayment(tenant, 1L, new BigDecimal("1000"), PaymentMethod.CASH, ""), "T10: Khach thue bi chan thu tien");

        // T02: Khach dang co HD ACTIVE bi chan lap them HD
        RoomDTO availCs1 = gw.getRooms(ql1, 1L).stream().filter(r -> r.status() == RoomStatus.AVAILABLE).findFirst().orElseThrow();
        expectError(50030, () -> gw.createContract(ql1, new CreateContractRequest("HD-T02", availCs1.id(), tenant.getUserId(),
                LocalDate.of(2026, 12, 1), LocalDate.of(2027, 12, 1), new BigDecimal("3500000"), new BigDecimal("3500000"),
                BigDecimal.ZERO, BigDecimal.ZERO, List.of(), List.of())), "T02: Khach dang thue bi chan ky HD thu 2");

        // T03: Ghi chi so dien giam
        ContractDTO p201 = gw.getContracts(ql1, 1L, ContractStatus.ACTIVE).stream().filter(c -> c.roomCode().equals("P201")).findFirst().orElseThrow();
        expectError(50115, () -> gw.recordMeterReading(nv1, new MeterReadingRequest(p201.id(), 2026, 12,
                new BigDecimal("1200"), new BigDecimal("50"), "", BigDecimal.ZERO, BigDecimal.ZERO, null, null, false)),
                "T03: Chi so dien moi nho hon thang 11 bi tu choi");

        // T04: Doi gia dien thang 01/2027 -> giu nguyen hoa don thang 11/2026
        InvoiceDTO p201Inv11Before = gw.getInvoices(ql1, 1L, 2026, 11, null).stream().filter(i -> i.roomCode().equals("P201")).findFirst().orElseThrow();
        gw.setUtilityRate(ql1, 1L, UtilityType.ELECTRIC, new BigDecimal("4000"), LocalDate.of(2027, 1, 1));
        InvoiceDTO p201Inv11After = gw.getInvoiceDetail(ql1, p201Inv11Before.id());
        check(p201Inv11Before.totalAmount().compareTo(new BigDecimal("4406000")) == 0
                && p201Inv11After.totalAmount().compareTo(new BigDecimal("4406000")) == 0,
                "T04: Hoa don P201 thang 11/2026 giu nguyen 4.406.000 d sau khi doi gia");

        // T05: Chot trung hoa don 11/2026
        expectError(50121, () -> gw.generateMonthlyInvoice(ql1, p201.id(), LocalDate.of(2026, 11, 1), LocalDate.of(2026, 11, 30)),
                "T05: Chan chot trung hoa don 11/2026");

        // T07: Thu vuot du no con lai (1.406.000)
        expectError(50132, () -> gw.recordPayment(nv1, p201Inv11Before.id(), new BigDecimal("1406001"), PaymentMethod.CASH, ""),
                "T07: Chan thu vuot du no con lai 1.406.000 d");

        // T08: Chan thanh ly khi con hoa don chua tra du
        expectError(50103, () -> gw.terminateContract(ql1, new TerminateContractRequest(p201.id(), LocalDate.now(), BigDecimal.ZERO, "")),
                "T08: Chan thanh ly khi P201 con du no");

        // T06: Thu dot 2 dung 1.406.000 -> PAID
        gw.recordPayment(nv1, p201Inv11Before.id(), new BigDecimal("1406000"), PaymentMethod.CASH, "Dot 2");
        InvoiceDTO paidInv = gw.getInvoiceDetail(ql1, p201Inv11Before.id());
        check(paidInv.status() == InvoiceStatus.PAID && paidInv.remainingDebt().signum() == 0,
                "T06: Hoa don P201 chuyen sang PAID sau khi thu du 1.406.000 d");

        // T11: Khach gui va huy phieu PENDING; khong huy duoc phieu IN_PROGRESS
        MaintenanceTicketDTO pendingTk = gw.createTenantTicket(tenant, p201.id(), "Điện", "Test T11", "Den hong");
        gw.cancelTenantTicket(tenant, pendingTk.id());
        check(gw.getMyTickets(tenant).stream().anyMatch(t -> t.id() == pendingTk.id() && t.status() == TicketStatus.CANCELLED),
                "T11a: Khach huy thanh cong phieu PENDING");
        expectError(50142, () -> gw.cancelTenantTicket(tenant, 2L), "T11b: Khach bi chan huy phieu IN_PROGRESS");

        // Kiem tra UC02 A2: khong khoa ADMIN cuoi cung
        StaffUserDTO adminUser = gw.getStaffUsers(admin).stream().filter(u -> u.role() == Role.ADMIN).findFirst().orElseThrow();
        expectError(0, () -> gw.saveStaff(admin, new StaffUserDTO(adminUser.id(), adminUser.username(), adminUser.fullName(),
                adminUser.phone(), Role.ADMIN, false, adminUser.branchIds()), null), "UC02 A2: Chan khoa tai khoan ADMIN cuoi cung");

        // Kiem tra UC03 A2: khong tam ngung co so con HD ACTIVE
        BranchDTO cs1 = gw.getBranches(admin).get(0);
        expectError(0, () -> gw.saveBranch(admin, new BranchDTO(cs1.id(), cs1.code(), cs1.name(), cs1.address(), cs1.phone(), false)),
                "UC03 A2: Chan tam ngung co so con hop dong ACTIVE");

        // CB04: Chan vuot suc chua phong khi co nguoi o ghep
        RoomDTO availRoom = gw.getRooms(ql1, 1L).stream().filter(r -> r.status() == RoomStatus.AVAILABLE).findFirst().orElseThrow();
        TenantDTO freeTenant = gw.getTenants(ql1, null, "001202000098").get(0);
        expectError(50027, () -> gw.createContract(ql1, new CreateContractRequest("HD-CAP", availRoom.id(), freeTenant.id(),
                LocalDate.of(2026, 12, 1), LocalDate.of(2027, 12, 1), new BigDecimal("4500000"), new BigDecimal("4500000"),
                BigDecimal.ZERO, BigDecimal.ZERO, List.of(1L, 2L, 3L, 4L), List.of())),
                "CB04: Chan lap hop dong vuot suc chua toi da cua phong");

        // CB05: Chan lap hop dong khi khach chua co tai khoan Portal (UC06)
        TenantDTO noAccountTenant = gw.getTenants(ql1, null, "001202000099").get(0);
        expectError(50031, () -> gw.createContract(ql1, new CreateContractRequest("HD-NOACC", availRoom.id(), noAccountTenant.id(),
                LocalDate.of(2026, 12, 1), LocalDate.of(2027, 12, 1), new BigDecimal("4500000"), new BigDecimal("4500000"),
                BigDecimal.ZERO, BigDecimal.ZERO, List.of(), List.of())),
                "CB05: Chan lap hop dong cho khach chua cap tai khoan UC06");

        // CB06: Chan doi don gia dien nuoc khong phai mung 1 dau thang
        expectError(547, () -> gw.setUtilityRate(ql1, 1L, UtilityType.WATER, new BigDecimal("30000"), LocalDate.of(2027, 2, 15)),
                "CB06: Chan doi don gia nuoc giua thang (khong phai ngay 1)");

        // CB08: Chan thay cong to nhung khong co ghi chu
        expectError(50114, () -> gw.recordMeterReading(nv1, new MeterReadingRequest(p201.id(), 2026, 12,
                new BigDecimal("10"), new BigDecimal("5"), "", BigDecimal.valueOf(20), BigDecimal.ZERO, BigDecimal.ZERO, null, false)),
                "CB08: Chan thay cong to thieu ghi chu bat buoc");

        // CB09: Chan huy hoa don da thu tien
        expectError(50160, () -> gw.cancelInvoice(ql1, p201Inv11Before.id(), "Test huy"),
                "CB09: Chan huy hoa don da thu tien");

        System.out.println("\nTOTAL PASSED: " + passed + " / " + passed);
    }
}
