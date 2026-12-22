# Quản lý chuỗi nhà trọ · Hướng dẫn cài đặt và chạy SQL

**Ngô Hồng Xuân Chiến · 75DCHT21226 · Lập trình và quản trị CSDL**

| Bạn muốn làm gì? | Bắt đầu ở đâu? |
|---|---|
| Cài bản DEMO để dùng lâu dài trong SSMS | Mục 1–3 bên dưới |
| Đã có CSDL, muốn xem 10 báo cáo | [Mở Q01–Q10](07_sample_queries.sql) sau khi kiểm tra đúng CSDL |
| Chạy lại 217 bài trên dữ liệu tạm | [Mục 5](#5-chạy-kiểm-thử) |
| Phục hồi từ tệp .bak | [Hướng dẫn phục hồi](13_Sao_luu_phuc_hoi/README.md). Bỏ qua bước tạo bảng và sinh dữ liệu mới. |

## 1. Chuẩn bị

- Dùng SQL Server Database Engine và SQL Server Management Studio (SSMS). Nhóm đã chạy trên SQL Server Express 2022 và 2025. Để cài từ đầu, dùng tài khoản có quyền tạo CSDL và các đối tượng bên trong.
- Giữ **database-programming** và **database-design** cùng cấp trong thư mục dự án. Khi làm việc với thư mục cục bộ cũ, script cũng hỗ trợ Chien và Ban_Diep; thay database-programming bằng Chien trong các lệnh bên dưới. Ba file của Diệp tạo 18 bảng nghiệp vụ, bổ sung ràng buộc và sinh dữ liệu. Xem [hướng dẫn dữ liệu](../database-design/README.md).
- Bộ tự động dùng PowerShell với tài khoản Windows hiện tại. Trên máy Chiến, instance chính là `.\SQLEXPRESS01` (2025), instance nguồn của T12 là `.\SQLEXPRESS` (2022). Chỉ cần một instance để cài DEMO thủ công.
- Các file SQL của Chiến có lệnh `USE QuanLyChuoiNhaTro`. **Chọn tên khác trên thanh công cụ SSMS vẫn có thể chạy nhầm CSDL.** Nếu dùng tên khác, thay toàn bộ chuỗi `QuanLyChuoiNhaTro` trong bản sao các file cài đặt, báo cáo và kiểm thử, kể cả điều kiện `DB_NAME()`.

## 2. Cài DEMO mới trong SSMS

Kết nối đúng instance, mở **New Query** ở master và chạy riêng đoạn sau. Nếu tên đã tồn tại, dừng tại đây. Muốn xem bản đang có thì chuyển sang mục 3. Muốn thử trên bản mới thì dùng tên khác như hướng dẫn ở mục 1.

```sql
USE master;
GO
IF DB_ID(N'QuanLyChuoiNhaTro') IS NOT NULL
    THROW 51900, N'CSDL đã tồn tại. Dừng cài mới.', 1;
EXEC (N'CREATE DATABASE [QuanLyChuoiNhaTro]');
GO
```

Mở lần lượt từng file bằng **File → Open → File**. Trong mỗi cửa sổ, chọn đúng CSDL vừa tạo, nhấn **F5** để chạy toàn bộ file và xem **Messages**. Nếu có lỗi, xử lý trước khi mở file tiếp theo. Ba file đầu dùng CSDL đang được chọn.

| Thứ tự | File | Kết quả |
|---:|---|---|
| 1 | [Ban_Diep/01_cau_truc.sql](../database-design/01_cau_truc.sql) | Tạo bảng, khóa và chỉ mục gốc |
| 2 | [Ban_Diep/02_bo_sung.sql](../database-design/02_bo_sung.sql) | Bổ sung ràng buộc |
| 3 | [Ban_Diep/05_du_lieu_mau.sql](../database-design/05_du_lieu_mau.sql) | Giữ `@mode='DEMO'` để chạy bộ kiểm thử chuẩn |
| 4 | [03_views.sql](03_views.sql) | 5 view báo cáo nghiệp vụ |
| 5 | [04_functions.sql](04_functions.sql) | 2 hàm tính chi phí điện nước và tỷ lệ lấp đầy |
| 6 | [05_triggers.sql](05_triggers.sql) | 8 trigger kiểm soát giá, thanh toán và chứng từ |
| 7 | [06_stored_procedures.sql](06_stored_procedures.sql) | 10 thủ tục nghiệp vụ và ghi nhật ký |
| 8 | [08_indexes.sql](08_indexes.sql) | 4 chỉ mục tối ưu truy vấn |
| 9 | [09_permissions.sql](09_permissions.sql) | 4 role, bảng ActorMap và lớp truy cập qlnt |

**Có hai file số 05.** Chạy file dữ liệu của Diệp đúng một lần trên CSDL mới, trước file trigger của Chiến. Không chạy lại trình sinh dữ liệu trên CSDL đã phát sinh ID. File 07 chỉ đọc dữ liệu, có thể mở sau khi cài xong.

| Chế độ | Cơ sở | Phòng | Khách | Tháng | Hóa đơn | Chi tiết |
|---|---:|---:|---:|---:|---:|---:|
| DEMO | 3 | 30 | 50 | 5 | 120 | 480 |
| STANDARD | 5 | 500 | 1.000 | 24 | 10.800 | 43.200 |
| STRESS | 10 | 2.500 | 5.000 | 24 | 54.000 | 216.000 |

## 3. Kiểm tra bản vừa cài

Chạy bằng tài khoản cài đặt trong cửa sổ đang chọn đúng CSDL. Đoạn này chỉ đọc. So sánh cột thực tế với cột dự kiến trên DEMO chưa chỉnh sửa.

```sql
SELECT DB_NAME() AS ten_csdl, @@SERVERNAME AS may_chu;
SELECT N'Bảng dbo' AS hang_muc, 18 AS du_kien, COUNT(*) AS thuc_te
FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo')
UNION ALL SELECT N'Bảng ActorMap',1,COUNT(*) FROM sys.tables WHERE object_id=OBJECT_ID('qlnt.ActorMap')
UNION ALL SELECT N'View dbo',5,COUNT(*) FROM sys.views WHERE schema_id=SCHEMA_ID('dbo')
UNION ALL SELECT N'Hàm dbo',2,COUNT(*) FROM sys.objects WHERE schema_id=SCHEMA_ID('dbo') AND type='FN'
UNION ALL SELECT N'Trigger bật',8,COUNT(*) FROM sys.triggers WHERE parent_class=1 AND is_disabled=0 AND is_ms_shipped=0
UNION ALL SELECT N'Thủ tục dbo',10,COUNT(*) FROM sys.procedures WHERE schema_id=SCHEMA_ID('dbo') AND is_ms_shipped=0
UNION ALL SELECT N'Index bước 08',4,COUNT(*) FROM sys.indexes WHERE is_disabled=0 AND name IN
('IX_Contracts_Room_Status','IX_Invoices_BillingPeriod','IX_Payments_PaidAt','IX_MeterReadings_Period')
UNION ALL SELECT N'Role',4,COUNT(*) FROM sys.database_principals WHERE type='R' AND name LIKE 'QLNT[_]A0[1-4][_]%';

SELECT COUNT(*) AS hoa_don, SUM(total_amount) AS tong_tien,
       (SELECT COUNT(*) FROM dbo.invoice_lines) AS chi_tiet,
       (SELECT SUM(amount) FROM dbo.payments) AS da_thu
FROM dbo.invoices;
```

DEMO gốc có 120 hóa đơn, 480 dòng chi tiết, tổng 544.839.000 đồng và đã thu 495.963.400 đồng. Schema `qlnt` có thêm các view và thủ tục phân quyền nên tổng số đối tượng toàn CSDL lớn hơn số riêng của `dbo`.

## 4. Chạy truy vấn và phân quyền

Mở [07_sample_queries.sql](07_sample_queries.sql) bằng tài khoản có quyền đọc dữ liệu gốc. Nhấn F5 để chạy cả 10 truy vấn hoặc bôi đen một khối từ USE đến GO. Sửa tham số DECLARE ở đầu khối để đổi cơ sở, phòng hoặc kỳ báo cáo.

- Q01–Q05 lần lượt xem phòng, chi tiết hóa đơn, doanh thu, tiêu thụ điện nước và công nợ quá hạn.
- Q06–Q10 xem tỷ lệ lấp đầy trên trung bình, tiền cọc, chi phí sự cố, biến động giá và lợi nhuận vận hành.
- Q03 và Q05 phụ thuộc ngày máy chủ. Q06 trả 0 dòng trên DEMO vì cả ba cơ sở đều có tỷ lệ lấp đầy 80%.

**Quyền ứng dụng.** A01 quản trị toàn chuỗi, A02 quản lý cơ sở được giao, A03 thực hiện nghiệp vụ nhân viên, A04 xem dữ liệu của khách và gửi hoặc hủy sự cố. Xem [ma trận quyền](11_tests/09_Permissions/README.md). Ứng dụng gọi view và thủ tục trong `qlnt`, ví dụ `qlnt.Invoices` và `qlnt.sp_RecordPayment`.

Bước 09 tạo cấu trúc phân quyền. Cấp tài khoản là bước riêng. Bảng `qlnt.ActorMap` nối SID của database user với nhân viên hoặc khách. Kết quả có thể trống nếu chưa ánh xạ, sai role, thiếu phân công cơ sở hoặc tài khoản đang khóa. User mẫu WITHOUT LOGIN chỉ dùng kiểm thử. Ứng dụng Java cần tài khoản được ánh xạ phù hợp với vai trò.

## 5. Chạy kiểm thử

Mở PowerShell **tại thư mục cha chứa database-programming và database-design**. Muốn chạy tất cả, chỉ cần lệnh sau.

```powershell
.\database-programming\17_Kiem_thu_tong_the\Run-All.ps1
```

Script dựng CSDL tạm từ mã nguồn. Cần quyền tạo, xóa CSDL thử, xem phiên chờ khóa, sao lưu và phục hồi. T12 còn cần hai instance và quyền trên thư mục tạm. Trước khi dùng trên máy khác, kiểm tra tên instance trong [Helpers.ps1](13_Sao_luu_phuc_hoi/Helpers.ps1), [Run-Step10.ps1](10_Dong_thoi/Run-Step10.ps1) và tên tài khoản dịch vụ SQL dùng cho thư mục sao lưu. Đổi tên kết nối trong cả hai script nếu cần.

| Phạm vi | Cách chạy và xem kết quả |
|---|---|
| 205 bài riêng lẻ | [Mục lục file SQL](11_tests/README.md). Chọn bài và F5 trên DEMO thử. ID tự tăng có thể nhảy sau ROLLBACK. |
| T01–T12 | `.\database-programming\10_Dong_thoi\Run-Step10.ps1`. Thêm `-Case T07` để thử riêng T07. [Hướng dẫn](10_Dong_thoi/README.md). Không F5 trực tiếp các file T. |
| Toàn bộ | [Biên bản](17_Kiem_thu_tong_the/README.md), [205 kết quả SQL](17_Kiem_thu_tong_the/SQL_001_205.csv), [nhật ký T01–T12](17_Kiem_thu_tong_the/T01_T12.txt) |

Lần chạy đã ghi nhận 205/205 bài SQL và 12/12 kịch bản đạt. Kết quả áp dụng cho tầng CSDL. Mỗi lần chạy lại sẽ cập nhật các tệp kết quả theo từng giai đoạn.

## 6. Đo hiệu năng và sao lưu

Chạy từng lệnh sau theo mục đích. Các lệnh này độc lập với bộ 217 bài.

| Mục đích | Lệnh PowerShell từ thư mục dự án |
|---|---|
| Đo trước và sau 4 index trên bản thử | `.\database-programming\12_do_hieu_nang\Run.ps1` |
| Dựng và sao lưu DEMO, thử phục hồi sang instance khác | `.\database-programming\13_Sao_luu_phuc_hoi\Run.ps1 -Mode Demo` |
| Sao lưu CSDL chính và thử phục hồi dưới tên mới | `.\database-programming\13_Sao_luu_phuc_hoi\Run.ps1 -Mode Main` |

- [Đo 4 index](12_do_hieu_nang/README.md) dùng 100.000 bản ghi mỗi bảng liên quan và ghi lại CSV, kế hoạch thực thi. [Đo Q01–Q10](12_do_hieu_nang/Ket_qua_Q01_Q10_STRESS.md) là phép đo riêng trên STRESS 54.000 hóa đơn trong 24 tháng.
- [Sao lưu và phục hồi](13_Sao_luu_phuc_hoi/README.md) có hướng dẫn mở .bak bằng SSMS. Các script dùng đúng tên instance và dịch vụ trên máy Chiến. Bản Main 2025 không dùng để phục hồi về 2022. Tệp .bak không được đưa vào Git. Sau phục hồi, kiểm tra lại SID và login trước khi dùng ứng dụng.
- Bước 14 là đợt dọn mã SQL, bước 16 là đợt rà soát tài liệu. Không có script cài đặt riêng cho hai bước này.
