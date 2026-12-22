package ui.contract;

import ui.contract.Models.*;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

/**
 * Hop dong tich hop giua tang UI (Long Dung) va tang Backend/Service (Xuan Bac).
 * Moi man hinh chi goi qua cac interface nay, KHONG goi truc tiep JDBC hay SQL.
 * Xem chi tiet tai docs/02_HOP_DONG_TICH_HOP_BACKEND.md.
 */
public interface BackendGateway {
    /** @return true neu dang ket noi SQL Server that qua JDBC; false neu dang dung du lieu gia lap. */
    boolean isLiveDatabase();

    /** @return mo ta ngan nguon du lieu (vi du: "SQL Server • QuanLyChuoiNhaTro" hoac "Chế độ Demo • Dữ liệu giả lập"). */
    String getConnectionLabel();

    // --- F01 / UC01: Xac thuc & Phien lam viec ---
    SessionContext loginStaff(String username, String password) throws ServiceException;
    SessionContext loginTenant(String username, String password) throws ServiceException;
    void changePassword(SessionContext session, String oldPassword, String newPassword) throws ServiceException;

    // --- F01 / UC02: Tai khoan & Phan quyen ---
    List<StaffUserDTO> getStaffUsers(SessionContext session) throws ServiceException;
    StaffUserDTO saveStaff(SessionContext session, StaffUserDTO dto, String rawPassword) throws ServiceException;

    // --- F02 / UC03-UC04: Co so, Loai phong & Phong tro ---
    List<BranchDTO> getBranches(SessionContext session) throws ServiceException;
    BranchDTO saveBranch(SessionContext session, BranchDTO dto) throws ServiceException;
    List<RoomTypeDTO> getRoomTypes(SessionContext session) throws ServiceException;
    List<RoomDTO> getRooms(SessionContext session, Long branchId) throws ServiceException;
    RoomDTO saveRoom(SessionContext session, long branchId, Long roomId, String roomCode,
                     long roomTypeId, int floorNo, RoomStatus status) throws ServiceException;

    // --- F03 / UC05: Dich vu & Bang gia ---
    List<ServiceDTO> getServices(SessionContext session) throws ServiceException;
    ServiceDTO saveService(SessionContext session, ServiceDTO dto) throws ServiceException;
    List<RoomRateDTO> getRoomRates(SessionContext session, Long branchId) throws ServiceException;
    RoomRateDTO setRoomRate(SessionContext session, long branchId, long roomTypeId,
                            BigDecimal monthlyPrice, LocalDate validFrom) throws ServiceException;
    List<UtilityRateDTO> getUtilityRates(SessionContext session, Long branchId) throws ServiceException;
    UtilityRateDTO setUtilityRate(SessionContext session, long branchId, UtilityType utilityType,
                                  BigDecimal unitPrice, LocalDate validFrom) throws ServiceException;

    // --- F04 / UC06: Khach thue & Cu tru ---
    List<TenantDTO> getTenants(SessionContext session, Long branchId, String keyword) throws ServiceException;
    TenantDTO findTenantByCitizenId(SessionContext session, String citizenId) throws ServiceException;
    TenantDTO saveTenant(SessionContext session, long branchId, TenantDTO dto,
                         String username, String rawPassword) throws ServiceException;

    // --- F05 / UC07-UC08: Hop dong & Thanh ly ---
    List<ContractDTO> getContracts(SessionContext session, Long branchId, ContractStatus status) throws ServiceException;
    ContractDTO getContractDetail(SessionContext session, long contractId) throws ServiceException;
    ContractDTO createContract(SessionContext session, CreateContractRequest req) throws ServiceException;
    BigDecimal getPendingDepositDeductionFees(SessionContext session, long contractId) throws ServiceException;
    int getUnpaidInvoiceCount(SessionContext session, long contractId) throws ServiceException;
    int getOpenTicketCount(SessionContext session, long contractId) throws ServiceException;
    BigDecimal terminateContract(SessionContext session, TerminateContractRequest req) throws ServiceException;

    // --- F06 / UC09: Chi so dien nuoc ---
    List<MeterReadingDTO> getMeterReadings(SessionContext session, Long branchId, int year, int month) throws ServiceException;
    BigDecimal[] getPreviousMeterReading(SessionContext session, long contractId, int year, int month) throws ServiceException;
    MeterReadingDTO recordMeterReading(SessionContext session, MeterReadingRequest req) throws ServiceException;

    // --- F07 / UC10-UC11: Hoa don & Thu tien ---
    List<InvoiceDTO> getInvoices(SessionContext session, Long branchId, Integer year, Integer month, InvoiceStatus status) throws ServiceException;
    InvoiceDTO getInvoiceDetail(SessionContext session, long invoiceId) throws ServiceException;
    InvoiceDTO generateMonthlyInvoice(SessionContext session, long contractId, LocalDate periodFrom, LocalDate periodTo) throws ServiceException;
    void cancelInvoice(SessionContext session, long invoiceId, String reason) throws ServiceException;
    PaymentDTO recordPayment(SessionContext session, long invoiceId, BigDecimal amount, PaymentMethod method, String note) throws ServiceException;

    // --- F08 / UC14-UC15: Su co & Bao cao ---
    List<MaintenanceTicketDTO> getTickets(SessionContext session, Long branchId, TicketStatus status) throws ServiceException;
    MaintenanceTicketDTO processTicket(SessionContext session, TicketProcessRequest req) throws ServiceException;
    DashboardSummaryDTO getDashboardSummary(SessionContext session, Long branchId) throws ServiceException;
    List<RevenueReportRow> getRevenueReport(SessionContext session, Long branchId, int year) throws ServiceException;
    List<OverdueReportRow> getOverdueInvoices(SessionContext session, Long branchId) throws ServiceException;
    List<DepositReportRow> getDepositSummary(SessionContext session, Long branchId) throws ServiceException;
    List<UtilityTopRow> getUtilityTop10(SessionContext session, Long branchId, int year, int month) throws ServiceException;
    List<MaintenanceCostRow> getMaintenanceCostReport(SessionContext session, Long branchId, LocalDate from, LocalDate until) throws ServiceException;
    List<ProfitReportRow> getProfitReport(SessionContext session, Long branchId, int year) throws ServiceException;

    // --- Cong khach thue (A04 / UC12-UC13) ---
    List<ContractDTO> getMyContracts(SessionContext session) throws ServiceException;
    List<MeterReadingDTO> getMyMeterReadings(SessionContext session) throws ServiceException;
    List<InvoiceDTO> getMyInvoices(SessionContext session) throws ServiceException;
    List<MaintenanceTicketDTO> getMyTickets(SessionContext session) throws ServiceException;
    MaintenanceTicketDTO createTenantTicket(SessionContext session, long contractId, String category,
                                            String title, String description) throws ServiceException;
    void cancelTenantTicket(SessionContext session, long ticketId) throws ServiceException;
}
