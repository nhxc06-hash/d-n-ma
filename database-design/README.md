# Quản lý chuỗi nhà trọ • Bản bổ sung thiết kế CSDL

Nguồn dieppro567-art/quan-ly-chuoi-nha-tro, commit bdcdd76. Dùng SQL Server và SSMS. Không cần đường dẫn ổ đĩa trên máy Diệp.

## Nếu đã có 18 bảng của Diệp

Sao lưu trước khi thay đổi. Chọn đúng CSDL trong SSMS, chỉ chạy 02_bo_sung.sql. Script thêm 8 CHECK, 1 UNIQUE và 1 FK kép, kiểm tra cả dữ liệu cũ. Nếu vi phạm, giao dịch hoàn tác và báo tên ràng buộc. Không tự xóa hoặc sửa dữ liệu. Không chạy 01 hay 05 trên bản đang sử dụng.

## Nếu muốn chạy thử từ đầu

1. Tạo CSDL trống riêng trong SSMS, ví dụ QuanLyTro_Demo. Chọn CSDL đó trong từng cửa sổ truy vấn.
2. Chạy 01_cau_truc.sql một lần. Đây là 18 bảng, khóa và chỉ mục gốc đã tách khỏi script tạo database. Sau đó chạy 02_bo_sung.sql.
3. Trước khi cài trigger của Chiến, mở 05_du_lieu_mau.sql, chọn @mode rồi chạy một lần. Mỗi bộ dùng một CSDL trống riêng vì script dựa vào ID tự tăng từ 1. Không dùng sau khi đã sinh ID. Bộ mẫu tự kiểm tra số dòng và tiền trước khi commit.

| @mode | Cơ sở | Phòng | Khách | Tháng | Hóa đơn | Dòng chi tiết |
|---|---:|---:|---:|---:|---:|---:|
| DEMO | 3 | 30 | 50 | 5 | 120 | 480 |
| STANDARD | 5 | 500 | 1000 | 24 | 10800 | 43200 |
| STRESS | 10 | 2500 | 5000 | 24 | 54000 | 216000 |

Dữ liệu giả lập kết thúc tháng 11/2026. Dùng mốc này khi chạy báo cáo. Tài khoản mẫu bị tắt, không có mật khẩu đăng nhập. Để demo Java, nhóm Backend cần cấp tài khoản theo cơ chế xác thực của ứng dụng. Dữ liệu chỉ phục vụ kiểm thử SQL, chưa mô phỏng toàn bộ T01–T12.

## Lưu ý cho người viết thủ tục

- Tháng lẻ lưu RENT với quantity = 1 và unit_price là số tiền đã tính tròn đến đồng. Không lưu 16/30 vào decimal(10,2). Mẫu T-SQL để đưa vào sp_GenerateMonthlyInvoice sau khi kiểm tra kỳ cùng tháng.

```sql
DECLARE @rent decimal(18,0)=3500000, @from date='20261115', @to date='20261130';
SELECT 1 AS quantity, CONVERT(decimal(18,0),
 ROUND(@rent * (DATEDIFF(day,@from,@to)+1) / DAY(EOMONTH(@from)),0)) AS unit_price;
-- 1 và 1866667
```

- Cho phép dòng ELECTRIC, ELECTRICITY hoặc WATER có lượng dùng bằng 0. Các loại khác phải dương. Dùng kỳ từ ngày đầu đến ngày cuối thực tế trong cùng tháng.
- Chống giá chồng lấn, hủy hóa đơn và gỡ phụ thu, bảo vệ chứng từ, đồng bộ thanh toán và phân quyền thuộc phần DBA. 02 chỉ kiểm tra ngày đầu tháng khi giá điện nước bắt đầu hiệu lực. FK kép không tự ngăn thu cùng một khoản qua cả hóa đơn và cọc.
- Xem ERD_3NF.md bằng GitHub hoặc trình Markdown hỗ trợ Mermaid. Tu_dien.md mô tả 151 cột. Quy ước số liệu giả lập dùng VNĐ.

## Kiểm tra đã thực hiện

SQL Server 2025 Express, schema riêng trong tempdb, 01 rồi 02 hai lần rồi 05 cho từng quy mô. Tất cả khớp bảng trên, tổng dòng khớp hóa đơn và phiếu thu khớp paid_amount. Thử cập nhật tháng thành 13 và gắn phí hợp đồng 1 vào hóa đơn hợp đồng 2 đều bị từ chối (547). Đã hoàn tác môi trường thử. Chưa đo Q01–Q10 hay thử trực tiếp SQL Server 2019/2022.
