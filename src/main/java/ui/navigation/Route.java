package ui.navigation;

import ui.contract.Models.Role;
import ui.theme.AppIcons;

import java.util.EnumSet;
import java.util.Set;

/**
 * Danh muc route man hinh va phan quyen truy cap theo 04 tac nhan A01-A04.
 */
public enum Route {
    // Chung cho Nhan vien A01-A03
    DASHBOARD("Tổng quan", "TỔNG QUAN", AppIcons.Name.DASHBOARD,
            EnumSet.of(Role.ADMIN, Role.MANAGER, Role.STAFF)),

    // F02 - Ha tang & Phong tro
    BRANCHES("Cơ sở trọ", "HỆ THỐNG & HẠ TẦNG", AppIcons.Name.BUILDING,
            EnumSet.of(Role.ADMIN)),
    SERVICES("Danh mục dịch vụ", "HỆ THỐNG & HẠ TẦNG", AppIcons.Name.TAG,
            EnumSet.of(Role.ADMIN)),
    STAFF("Tài khoản & phân quyền", "HỆ THỐNG & HẠ TẦNG", AppIcons.Name.SHIELD,
            EnumSet.of(Role.ADMIN)),
    ROOMS("Sơ đồ & quản lý phòng", "VẬN HÀNH CƠ SỞ", AppIcons.Name.ROOM,
            EnumSet.of(Role.ADMIN, Role.MANAGER, Role.STAFF)),
    RATES("Bảng giá & đơn giá", "VẬN HÀNH CƠ SỞ", AppIcons.Name.TAG,
            EnumSet.of(Role.ADMIN, Role.MANAGER)),

    // F04-F05 - Khach thue & Hop dong
    TENANTS("Khách thuê & cư trú", "VẬN HÀNH CƠ SỞ", AppIcons.Name.USERS,
            EnumSet.of(Role.ADMIN, Role.MANAGER, Role.STAFF)),
    CONTRACTS("Hợp đồng & thanh lý", "VẬN HÀNH CƠ SỞ", AppIcons.Name.CONTRACT,
            EnumSet.of(Role.ADMIN, Role.MANAGER, Role.STAFF)),

    // F06-F07 - Dien nuoc & Hoa don
    METER_READINGS("Ghi chỉ số điện nước", "TÀI CHÍNH & HÓA ĐƠN", AppIcons.Name.BOLT,
            EnumSet.of(Role.MANAGER, Role.STAFF)),
    INVOICES("Hóa đơn & thu tiền", "TÀI CHÍNH & HÓA ĐƠN", AppIcons.Name.INVOICE,
            EnumSet.of(Role.ADMIN, Role.MANAGER, Role.STAFF)),

    // F08 - Su co & Bao cao
    MAINTENANCE("Sự cố & bảo trì", "SỰ CỐ & BÁO CÁO", AppIcons.Name.WRENCH,
            EnumSet.of(Role.ADMIN, Role.MANAGER, Role.STAFF)),
    REPORTS("Báo cáo & thống kê", "SỰ CỐ & BÁO CÁO", AppIcons.Name.CHART,
            EnumSet.of(Role.ADMIN, Role.MANAGER)),

    // Cong khach thue A04
    TENANT_CONTRACT("Hợp đồng của tôi", "CỔNG KHÁCH THUÊ", AppIcons.Name.HOME,
            EnumSet.of(Role.TENANT)),
    TENANT_INVOICES("Điện nước & hóa đơn", "CỔNG KHÁCH THUÊ", AppIcons.Name.INVOICE,
            EnumSet.of(Role.TENANT)),
    TENANT_TICKETS("Yêu cầu sửa chữa", "CỔNG KHÁCH THUÊ", AppIcons.Name.WRENCH,
            EnumSet.of(Role.TENANT));

    private final String label;
    private final String group;
    private final AppIcons.Name icon;
    private final Set<Role> allowedRoles;

    Route(String label, String group, AppIcons.Name icon, Set<Role> allowedRoles) {
        this.label = label;
        this.group = group;
        this.icon = icon;
        this.allowedRoles = allowedRoles;
    }

    public String getLabel() { return label; }
    public String getGroup() { return group; }
    public AppIcons.Name getIcon() { return icon; }

    public boolean isAllowedFor(Role role) {
        return role != null && allowedRoles.contains(role);
    }

    public static Route defaultRouteFor(Role role) {
        return role == Role.TENANT ? TENANT_CONTRACT : DASHBOARD;
    }
}
