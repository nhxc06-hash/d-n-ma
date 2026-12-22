# Kiểm thử quản lý chuỗi nhà trọ

[Chạy toàn bộ 205 bài SQL và T01–T12](../17_Kiem_thu_tong_the/README.md). Bài 1–4 kiểm tra Function, bài 5–14 kiểm tra View. Giữ mã bài gốc để đối chiếu biên bản.

**Bước 10** dùng [PowerShell](../10_Dong_thoi/README.md) để chạy T01–T12 trên CSDL tạm. Không F5 các file T trong SSMS.

Các bước trước dùng F5 trong SSMS với bộ DEMO ban đầu của QuanLyChuoiNhaTro và các đối tượng liên quan đã được tạo. Các bài ghi dữ liệu dùng ROLLBACK, số ID tự tăng có thể nhảy.

Bước | Bài | Chức năng | File
---|---|---|---
3.1 | 5–6 | Tình trạng phòng | [v_RoomCurrentStatus](03_View/3.1_v_RoomCurrentStatus.sql)
3.2 | 7–8 | Doanh thu | [v_MonthlyBranchRevenue](03_View/3.2_v_MonthlyBranchRevenue.sql)
3.3 | 9–10 | Hóa đơn quá hạn | [v_OverdueInvoices](03_View/3.3_v_OverdueInvoices.sql)
3.4 | 11–12 | Quỹ tiền cọc | [v_DepositSummary](03_View/3.4_v_DepositSummary.sql)
3.5 | 13–14 | Cổng khách thuê | [v_TenantPortalSummary](03_View/3.5_v_TenantPortalSummary.sql)
4.1 | 1–3 | Tiền điện nước | [fn_CalculateUtilityCost](04_Function/4.1_fn_CalculateUtilityCost.sql)
4.2 | 4 | Tỷ lệ lấp đầy | [fn_GetRoomOccupancyRate](04_Function/4.2_fn_GetRoomOccupancyRate.sql)
5.1 | 15–16 | Giá phòng | [trg_PreventOverlappingRoomRates](05_Trigger/5.1_trg_PreventOverlappingRoomRates.sql)
5.2 | 17–18 | Giá điện nước | [trg_PreventOverlappingUtilityRates](05_Trigger/5.2_trg_PreventOverlappingUtilityRates.sql)
5.3 | 19–20 | Đồng bộ thanh toán | [trg_SyncInvoicePaidAmount](05_Trigger/5.3_trg_SyncInvoicePaidAmount.sql)
5.4 | 21–22 | Bảo vệ phiếu thu | [trg_ProtectPayments](05_Trigger/5.4_trg_ProtectPayments.sql)
5.5 | 23–26 | Bảo vệ hóa đơn | [trg_ProtectInvoices](05_Trigger/5.5_trg_ProtectInvoices.sql)
5.6.1 | 27 | Bảo vệ hợp đồng | [trg_ProtectContracts](05_Trigger/5.6.1_trg_ProtectContracts.sql)
5.6.2 | 28–29 | Bảo vệ chi tiết hóa đơn | [trg_ProtectInvoiceLines](05_Trigger/5.6.2_trg_ProtectInvoiceLines.sql)
5.6.3 | 30–31 | Bảo vệ chỉ số | [trg_ProtectMeterReadings](05_Trigger/5.6.3_trg_ProtectMeterReadings.sql)
6.1 | 32–36 | Nhật ký | [sp_WriteAuditLog](06_Stored_Procedure/6.1_sp_WriteAuditLog.sql)
6.2 | 37–46 | Lập hợp đồng | [sp_CreateContract](06_Stored_Procedure/6.2_sp_CreateContract.sql)
6.3 | 47–52 | Thanh lý hợp đồng | [sp_TerminateContract](06_Stored_Procedure/6.3_sp_TerminateContract.sql)
6.4 | 53–60 | Ghi chỉ số | [sp_RecordMeterReading](06_Stored_Procedure/6.4_sp_RecordMeterReading.sql)
6.5 | 61–66 | Chốt hóa đơn | [sp_GenerateMonthlyInvoice](06_Stored_Procedure/6.5_sp_GenerateMonthlyInvoice.sql)
6.6 | 67–71 | Thu tiền | [sp_RecordPayment](06_Stored_Procedure/6.6_sp_RecordPayment.sql)
6.7 | 72–74 | Khách gửi sự cố | [sp_CreateTenantTicket](06_Stored_Procedure/6.7_sp_CreateTenantTicket.sql)
6.8 | 75–77 | Khách hủy phiếu | [sp_CancelTenantTicket](06_Stored_Procedure/6.8_sp_CancelTenantTicket.sql)
6.9 | 78–83 | Xử lý sự cố | [sp_ProcessTicket](06_Stored_Procedure/6.9_sp_ProcessTicket.sql)
6.10 | 84–87 | Hủy hóa đơn | [sp_CancelInvoice](06_Stored_Procedure/6.10_sp_CancelInvoice.sql)
7.1 | 88–91 | Tình trạng phòng và khách đại diện tại một cơ sở | [Q01](07_Queries/Q01_Trang_thai_phong.sql)
7.2 | 92–96 | Chi tiết hóa đơn và từng lần thu tiền của một phòng | [Q02](07_Queries/Q02_Chi_tiet_hoa_don.sql)
7.3 | 97–101 | Doanh thu từng cơ sở trong 12 tháng, kể cả tháng không phát sinh | [Q03](07_Queries/Q03_Doanh_thu_12_thang.sql)
7.4 | 102–105 | Top 10 phòng theo từng loại điện, nước trong kỳ | [Q04](07_Queries/Q04_Top_dien_nuoc.sql)
7.5 | 106–108 | Công nợ quá hạn hiện còn theo khách, phòng và hóa đơn | [Q05](07_Queries/Q05_Cong_no_qua_han.sql)
7.6 | 109–112 | Cơ sở có tỷ lệ lấp đầy cao hơn toàn chuỗi | [Q06](07_Queries/Q06_Lap_day_tren_trung_binh.sql)
7.7 | 113–118 | Đối soát tiền cọc theo cơ sở | [Q07](07_Queries/Q07_Quy_tien_coc.sql)
7.8 | 119–123 | Chi phí sự cố đã hoàn thành theo loại lỗi và bên chịu phí | [Q08](07_Queries/Q08_Chi_phi_bao_tri.sql)
7.9 | 124–128 | Biến động giá phòng, điện và nước của một cơ sở | [Q09](07_Queries/Q09_Lich_su_gia.sql)
7.10 | 129–133 | Lợi nhuận gộp vận hành từng tháng và cơ sở | [Q10](07_Queries/Q10_Hieu_qua_van_hanh.sql)
8.1 | 134–138 | Hợp đồng theo phòng và trạng thái | [IX_Contracts_Room_Status](08_Indexes/8.1_IX_Contracts_Room_Status.sql)
8.2 | 139–143 | Hóa đơn theo kỳ và trạng thái | [IX_Invoices_BillingPeriod](08_Indexes/8.2_IX_Invoices_BillingPeriod.sql)
8.3 | 144–148 | Tiền thực thu theo thời gian | [IX_Payments_PaidAt](08_Indexes/8.3_IX_Payments_PaidAt.sql)
8.4 | 149–153 | Tiêu thụ điện nước theo kỳ và hợp đồng | [IX_MeterReadings_Period](08_Indexes/8.4_IX_MeterReadings_Period.sql)
9.1 | 154–164 | Phân quyền A01_ADMIN | [QLNT_A01_ADMIN](09_Permissions/9.1_A01_ADMIN.sql)
9.2 | 165–178 | Phân quyền A02_MANAGER | [QLNT_A02_MANAGER](09_Permissions/9.2_A02_MANAGER.sql)
9.3 | 179–191 | Phân quyền A03_STAFF | [QLNT_A03_STAFF](09_Permissions/9.3_A03_STAFF.sql)
9.4 | 192–205 | Phân quyền A04_TENANT | [QLNT_A04_TENANT](09_Permissions/9.4_A04_TENANT.sql)
10.1 | 206 | Hai quản lý ký hợp đồng cùng phòng 25 | [T01](../10_Dong_thoi/T01_Trung_phong.sql)
10.2 | 207 | Khách cơ sở 2 không được đứng tên thêm ở cơ sở 1 | [T02](../10_Dong_thoi/T02_Khach_dang_thue.sql)
10.3 | 208 | Từ chối chỉ số 1.240 sau kỳ 1.250 ở thủ tục và CHECK | [T03](../10_Dong_thoi/T03_Chi_so_giam.sql)
10.4 | 209 | Đổi giá tháng sau, giữ nguyên hóa đơn đã chốt | [T04](../10_Dong_thoi/T04_Gia_lich_su.sql)
10.5 | 210 | Chốt tháng 11/2026 đồng thời và chốt lại sau khi đã lưu | [T05](../10_Dong_thoi/T05_Trung_hoa_don.sql)
10.6 | 211 | Thu 3.000.000 rồi 1.406.000 đồng | [T06](../10_Dong_thoi/T06_Thu_hai_dot.sql)
10.7 | 212 | Hai phiên cùng thu 3 triệu trên hóa đơn 4.406.000 đồng | [T07](../10_Dong_thoi/T07_Thu_vuot_no.sql)
10.8 | 213 | Chặn thanh lý khi còn một hóa đơn trả thiếu | [T08](../10_Dong_thoi/T08_Thanh_ly_con_no.sql)
10.9 | 214 | Quản lý Cầu Giấy không thấy và không thể thanh lý hợp đồng Hà Đông | [T09](../10_Dong_thoi/T09_Khac_co_so.sql)
10.10 | 215 | Khách chỉ xem hóa đơn của mình, không chốt hoặc thu tiền | [T10](../10_Dong_thoi/T10_Quyen_khach.sql)
10.11 | 216 | Hủy khi chờ, từ chối sau khi tiếp nhận | [T11](../10_Dong_thoi/T11_Huy_su_co.sql)
10.12 | 217 | Sao lưu và phục hồi sang instance khác | [T12](../10_Dong_thoi/T12_Phuc_hoi.sql)

[Thử đồng thời C1 và C2](../10_Dong_thoi/C1_C2_Hai_phien.sql) dùng hai cửa sổ trên bản sao riêng vì có COMMIT. Đọc hướng dẫn bên trong trước khi chạy.





