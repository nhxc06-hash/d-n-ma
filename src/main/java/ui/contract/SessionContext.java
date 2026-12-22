package ui.contract;

import ui.contract.Models.ActorType;
import ui.contract.Models.Role;

import java.util.Collections;
import java.util.List;

/**
 * Thong tin phien dang nhap cho ca 04 tac nhan A01-A04.
 * Khop nguyen tac BR01: A01 toan chuoi, A02/A03 theo co so phan cong, A04 chi du lieu ca nhan.
 */
public final class SessionContext {
    private final ActorType actorType;
    private final Role role;
    private final long userId;
    private final String username;
    private final String fullName;
    private final List<Long> assignedBranchIds;
    private final Long activeContractId;

    public SessionContext(ActorType actorType, Role role, long userId, String username,
                          String fullName, List<Long> assignedBranchIds, Long activeContractId) {
        this.actorType = actorType;
        this.role = role;
        this.userId = userId;
        this.username = username;
        this.fullName = fullName;
        this.assignedBranchIds = assignedBranchIds == null
                ? List.of() : Collections.unmodifiableList(assignedBranchIds);
        this.activeContractId = activeContractId;
    }

    public ActorType getActorType() { return actorType; }
    public Role getRole() { return role; }
    public long getUserId() { return userId; }
    public String getUsername() { return username; }
    public String getFullName() { return fullName; }
    public List<Long> getAssignedBranchIds() { return assignedBranchIds; }
    public Long getActiveContractId() { return activeContractId; }

    public boolean isAdmin() { return role == Role.ADMIN; }
    public boolean isManager() { return role == Role.MANAGER; }
    public boolean isStaff() { return role == Role.STAFF; }
    public boolean isTenant() { return role == Role.TENANT; }
    public boolean isEmployee() { return actorType == ActorType.STAFF; }

    public boolean canAccessBranch(long branchId) {
        if (isAdmin()) return true;
        return assignedBranchIds.contains(branchId);
    }

    public String getRoleDisplay() {
        return switch (role) {
            case ADMIN -> "A01 • Chủ chuỗi";
            case MANAGER -> "A02 • Quản lý cơ sở";
            case STAFF -> "A03 • Nhân viên vận hành";
            case TENANT -> "A04 • Khách thuê";
        };
    }

    public String getInitials() {
        String[] parts = fullName.trim().split("\\s+");
        if (parts.length == 0 || parts[0].isEmpty()) return "?";
        if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
        return (parts[parts.length - 2].substring(0, 1) + parts[parts.length - 1].substring(0, 1)).toUpperCase();
    }
}
