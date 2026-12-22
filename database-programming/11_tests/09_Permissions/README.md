# Bước 9 • Phân quyền quản lý chuỗi nhà trọ

Chạy [09_permissions.sql](../../09_permissions.sql) sau khi có bảng, view, trigger và thủ tục nghiệp vụ. Trên máy Chiến đã cài vào QuanLyChuoiNhaTro. Phần này dùng schema qlnt riêng. Hệ thống có 18 bảng nghiệp vụ dbo và thêm một bảng kỹ thuật qlnt.ActorMap.

| Vai trò SQL | Phạm vi và nghiệp vụ | Bài | Kết quả DEMO |
|---|---|---|---|
| QLNT_A01_ADMIN | Xem toàn chuỗi, đối soát, xem nhật ký, quản lý cơ sở, dịch vụ, tài khoản nhân viên và phân công | [154–164](9.1_A01_ADMIN.sql) | 11/11 |
| QLNT_A02_MANAGER | Cơ sở được giao, phòng, giá, hồ sơ, hợp đồng, hóa đơn, thanh toán, chỉ số, sự cố, báo cáo | [165–178](9.2_A02_MANAGER.sql) | 14/14 |
| QLNT_A03_STAFF | Cơ sở được giao, hồ sơ, chỉ số, thu tiền, sự cố. Không chốt hóa đơn hoặc xem báo cáo quản lý | [179–191](9.3_A03_STAFF.sql) | 13/13 |
| QLNT_A04_TENANT | Xem hợp đồng, thành viên, dịch vụ, chỉ số, hóa đơn, lịch sử thu và sự cố của mình. Gửi, hủy phiếu theo UC13 | [192–205](9.4_A04_TENANT.sql) | 14/14 |

## Chạy thử trong SSMS

Mở đúng một file bằng quyền DBA trên bộ DEMO gốc, nhấn F5 và xem bảng kết quả cuối. Mỗi file tạo một user WITHOUT LOGIN rồi xóa khi kết thúc. Từng bài gán quyền, mở tài khoản mẫu và ghi dữ liệu trong giao dịch rồi hoàn tác. ID tự tăng có thể nhảy. Nếu dừng giữa chừng, đóng phiên thử và kiểm tra user Test09 còn sót trước khi chạy lại.

PASS nghĩa là mã thực tế trùng mã mong đợi. Ví dụ, 229 là SQL Server từ chối quyền. 50100 là vi phạm phạm vi cơ sở, 50140 là vi phạm quyền chủ hợp đồng. Các ca bị chặn đúng yêu cầu cũng được tính PASS. Đã chạy cả 4 file riêng trên CSDL DEMO tạm, còn 0 ánh xạ và 0 user thử sau khi hoàn tất.

## Tích hợp với Java

1. Phiên bản MyConnection hiện kết nối bằng một tài khoản JDBC chung. SQL chỉ thấy danh tính của kết nối. Đổi vai trò trong Session Java không tự đổi database user.
2. Phương án đã kiểm thử cần mỗi người một database user riêng, quyền tối thiểu. DBA gắn user với đúng một role, ánh xạ SID của user vào một trong hai cột staff_id hoặc tenant_id. Tài khoản nghiệp vụ phải đang hoạt động. A02/A03 cần có dòng phân công trong dbo.staff_branches. Thu hồi khi người dùng chuyển việc, xóa ánh xạ và gỡ role trước khi tái sử dụng tài khoản. Không cấp db_owner, db_datareader, db_datawriter hoặc quyền trực tiếp vào dbo cho các user này.
3. DAO đọc các view qlnt và gọi thủ tục qlnt bằng câu lệnh tham số hóa. Những thủ tục này tự lấy người thao tác theo SID. Ví dụ, qlnt.sp_RecordPayment bỏ tham số staff_id của người thu. qlnt.sp_CreateContract vẫn nhận tenant_id vì đây là khách đại diện của hợp đồng. Giữ kiểm tra vai trò và quyền sở hữu tại Service.
4. Nếu nhóm giữ một tài khoản JDBC chung, cần thiết kế lại cách chuyển danh tính qua một tầng dịch vụ tin cậy trước khi dùng phân quyền theo từng người. Không gán cả bốn role cho tài khoản chung. Các truy vấn báo cáo dbo trong file 07 chạy bằng tài khoản học tập, không cấp trực tiếp quyền đọc bảng gốc để chạy chúng từ Java.

Ví dụ minh họa gắn user đã được DBA tạo và xác minh, chỉ thực hiện sau khi thay tên và mã nhân viên đúng người.

```sql
-- Ví dụ cho A02, không tự chạy khi cài
-- ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [UserQuanLyDaXacMinh];
-- INSERT qlnt.ActorMap(user_sid,staff_id)
-- SELECT sid,2 FROM sys.database_principals WHERE name=N'UserQuanLyDaXacMinh';
```

Tài liệu Microsoft về [ngữ cảnh EXECUTE AS](https://learn.microsoft.com/en-us/sql/t-sql/statements/execute-as-transact-sql?view=sql-server-ver17) và [quyền SQL Server](https://learn.microsoft.com/en-us/sql/relational-databases/security/permissions-database-engine?view=sql-server-ver17).
