package ui.contract;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

/**
 * Tap hop Enum va DTO dung chung giua UI (Long Dung) va tang Service (Xuan Bac).
 * Bam sat luoc do 18 bang trong diep-database/01_cau_truc.sql va 03_views.sql.
 */
public final class Models {
    private Models() {}

    public enum ActorType { STAFF, TENANT }
    public enum Role { ADMIN, MANAGER, STAFF, TENANT }
    public enum RoomStatus { AVAILABLE, OCCUPIED, MAINTENANCE }
    public enum ContractStatus { ACTIVE, TERMINATED }
    public enum InvoiceStatus { UNPAID, PARTIALLY_PAID, PAID, CANCELLED }
    public enum PaymentMethod { CASH, TRANSFER }
    public enum UtilityType { ELECTRIC, WATER }
    public enum CalcMethod { PER_ROOM, PER_PERSON }
    public enum TicketStatus { PENDING, IN_PROGRESS, RESOLVED, CANCELLED }
    public enum PayerType { OWNER, TENANT }
    public enum ChargeMethod { INVOICE, DEPOSIT }
    public enum ReportedByType { STAFF, TENANT }

    public record BranchDTO(long id, String code, String name, String address, String phone, boolean active) {
        @Override public String toString() { return code + " - " + name; }
    }

    public record RoomTypeDTO(long id, String code, String name, BigDecimal areaM2, int maxOccupants, String description) {
        @Override public String toString() { return name + " (" + maxOccupants + " người, " + areaM2 + " m²)"; }
    }

    public record ServiceDTO(long id, String code, String name, String unit, BigDecimal defaultPrice,
                             CalcMethod calcMethod, boolean active) {
        @Override public String toString() { return name + " (" + defaultPrice + "đ/" + unit + ")"; }
    }

    public record StaffUserDTO(long id, String username, String fullName, String phone, Role role,
                               boolean active, List<Long> branchIds) {}

    public record RoomDTO(long id, long branchId, String branchName, long roomTypeId, String roomTypeName,
                          int maxOccupants, String roomCode, int floorNo, RoomStatus status,
                          BigDecimal currentRate, Long activeContractId, String tenantName,
                          String tenantPhone, BigDecimal agreedRent, BigDecimal totalDebt) {
        @Override public String toString() { return roomCode + " - Tầng " + floorNo + " (" + branchName + ")"; }
    }

    public record RoomRateDTO(long id, long branchId, String branchName, long roomTypeId, String roomTypeName,
                              BigDecimal monthlyPrice, LocalDate validFrom, LocalDate validTo) {}

    public record UtilityRateDTO(long id, long branchId, String branchName, UtilityType utilityType,
                                 BigDecimal unitPrice, LocalDate validFrom, LocalDate validTo) {}

    public record TenantDTO(long id, String citizenId, String username, String fullName, String phone,
                            String gender, LocalDate dob, String hometown, String tempResidenceStatus,
                            boolean portalActive, boolean hasActiveContract, Long activeBranchId) {
        @Override public String toString() { return fullName + " (" + citizenId + ")"; }
    }

    public record ContractMemberDTO(long tenantId, String fullName, String citizenId, String phone,
                                    LocalDate joinedAt, LocalDate leftAt) {}

    public record ContractServiceDTO(long serviceId, String serviceName, String unit, BigDecimal unitPrice,
                                     int quantity, CalcMethod calcMethod, LocalDate startDate, LocalDate endDate) {}

    public record ContractDTO(long id, String contractNo, long branchId, String branchName,
                              long roomId, String roomCode, long tenantId, String tenantName, String tenantPhone,
                              LocalDate startDate, LocalDate endDate, BigDecimal agreedRent,
                              BigDecimal initialElectric, BigDecimal initialWater,
                              BigDecimal depositAmount, BigDecimal depositDeduction,
                              String deductionReason, BigDecimal refundAmount,
                              LocalDateTime terminatedAt, ContractStatus status,
                              long createdBy, List<ContractMemberDTO> members,
                              List<ContractServiceDTO> services) {
        @Override public String toString() { return contractNo + " | " + roomCode + " - " + tenantName; }
    }

    public record CreateContractRequest(String contractNo, long roomId, long tenantId,
                                        LocalDate startDate, LocalDate endDate, BigDecimal agreedRent,
                                        BigDecimal depositAmount, BigDecimal initialElectric,
                                        BigDecimal initialWater, List<Long> memberIds,
                                        List<ServiceSelection> services) {}

    public record ServiceSelection(long serviceId, int quantity) {}

    public record TerminateContractRequest(long contractId, LocalDate returnDate,
                                           BigDecimal depositDeduction, String deductionReason) {}

    public record MeterReadingDTO(long id, long contractId, String contractNo, long branchId, String branchName,
                                  String roomCode, int floorNo, String tenantName,
                                  int billingYear, int billingMonth,
                                  BigDecimal elecOld, BigDecimal elecNew, BigDecimal elecReplacedUsage,
                                  BigDecimal waterOld, BigDecimal waterNew, BigDecimal waterReplacedUsage,
                                  String note, LocalDateTime recordedAt, String recordedByName,
                                  boolean hasActiveInvoice) {
        public BigDecimal elecUsage() {
            return elecNew.subtract(elecOld).add(elecReplacedUsage != null ? elecReplacedUsage : BigDecimal.ZERO);
        }
        public BigDecimal waterUsage() {
            return waterNew.subtract(waterOld).add(waterReplacedUsage != null ? waterReplacedUsage : BigDecimal.ZERO);
        }
    }

    public record MeterReadingRequest(long contractId, int billingYear, int billingMonth,
                                      BigDecimal elecNew, BigDecimal waterNew, String note,
                                      BigDecimal elecReplacedUsage, BigDecimal waterReplacedUsage,
                                      BigDecimal elecReset, BigDecimal waterReset, boolean edit) {}

    public record InvoiceLineDTO(int lineNo, String lineType, String description,
                                 BigDecimal quantity, BigDecimal unitPrice, BigDecimal lineAmount) {}

    public record PaymentDTO(long id, String receiptNo, long invoiceId, String invoiceNo,
                             BigDecimal amount, PaymentMethod paymentMethod,
                             LocalDateTime paidAt, String receivedByName, String note) {}

    public record InvoiceDTO(long id, String invoiceNo, long contractId, String contractNo,
                             long branchId, String branchName, String roomCode, String tenantName,
                             int billingYear, int billingMonth, LocalDate periodFrom, LocalDate periodTo,
                             BigDecimal totalAmount, BigDecimal paidAmount, InvoiceStatus status,
                             LocalDateTime issuedAt, LocalDate dueDate,
                             List<InvoiceLineDTO> lines, List<PaymentDTO> payments) {
        public BigDecimal remainingDebt() {
            return totalAmount.subtract(paidAmount);
        }
    }

    public record MaintenanceTicketDTO(long id, String ticketNo, long branchId, String branchName,
                                       long roomId, String roomCode, Long contractId, String tenantName,
                                       ReportedByType reportedByType, Long handledById, String handledByName,
                                       String category, String title, String description,
                                       BigDecimal repairCost, PayerType payerType, ChargeMethod chargeMethod,
                                       Long chargedInvoiceId, TicketStatus status,
                                       LocalDateTime reportedAt, LocalDateTime resolvedAt) {}

    public record TicketProcessRequest(String action, Long ticketId, Long roomId,
                                       String category, String title, String description,
                                       BigDecimal repairCost, PayerType payerType,
                                       ChargeMethod chargeMethod, Long handledById) {}

    // --- Dashboard & Reports ---
    public record BranchOccupancyDTO(long branchId, String branchName, int totalRooms,
                                     int occupiedRooms, int availableRooms, int maintenanceRooms) {
        public double occupancyRate() {
            return totalRooms == 0 ? 0.0 : (occupiedRooms * 100.0) / totalRooms;
        }
    }

    public record DashboardSummaryDTO(int totalBranches, int totalRooms, int occupiedRooms,
                                      int availableRooms, int maintenanceRooms,
                                      BigDecimal monthlyBilled, BigDecimal monthlyCollected,
                                      BigDecimal overdueDebt, int overdueCount,
                                      BigDecimal depositHeld, int openTickets,
                                      List<BranchOccupancyDTO> branchOccupancies) {
        public double occupancyRate() {
            return totalRooms == 0 ? 0.0 : (occupiedRooms * 100.0) / totalRooms;
        }
    }

    public record RevenueReportRow(long branchId, String branchName, int year, int month,
                                   BigDecimal totalBilled, BigDecimal totalCollected) {}

    public record OverdueReportRow(long branchId, String branchName, String roomCode, String tenantName,
                                   String tenantPhone, String contractNo, String invoiceNo,
                                   int billingMonth, int billingYear, BigDecimal totalAmount,
                                   BigDecimal paidAmount, BigDecimal remainingDebt,
                                   LocalDate dueDate, long overdueDays, InvoiceStatus status) {}

    public record DepositReportRow(long branchId, String branchName, int totalContracts, int activeContracts,
                                   BigDecimal totalReceived, BigDecimal totalHeld,
                                   BigDecimal totalDeducted, BigDecimal totalRefunded) {
        public BigDecimal discrepancy() {
            return totalReceived.subtract(totalHeld).subtract(totalDeducted).subtract(totalRefunded);
        }
    }

    public record UtilityTopRow(long branchId, String branchName, String roomCode, String utilityType,
                                String unit, BigDecimal usage, int rankInBranch) {}

    public record MaintenanceCostRow(String category, int ticketCount, BigDecimal ownerCost,
                                     BigDecimal tenantCost, BigDecimal totalCost, boolean totalRow) {}

    public record ProfitReportRow(long branchId, String branchName, int year, int month,
                                  BigDecimal billedAmount, BigDecimal collectedAmount,
                                  BigDecimal repairCost) {
        public BigDecimal grossProfit() {
            return billedAmount.subtract(repairCost);
        }
    }
}
