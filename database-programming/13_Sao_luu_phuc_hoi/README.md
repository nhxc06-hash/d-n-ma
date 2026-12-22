# Bước 13 – Sao lưu và phục hồi SQL Server

| Bản lưu | Nguồn | Phục hồi đã thử | Kết quả |
|---|---|---|---|
| DEMO 2022 | Dựng mới từ SQL của Diệp và Chiến trên SQLEXPRESS | SQLEXPRESS01 (2025) | [Đạt](QuanLyNhaTro_Demo_2022_20261220_060712.txt) |
| Main 2025 | QuanLyChuoiNhaTro trên SQLEXPRESS01 | Tên CSDL mới trên cùng instance 2025 | [Đạt](QuanLyNhaTro_Main_2025_20261220_060715.txt) |

Dùng DEMO khi trình bày hoặc nộp dữ liệu mẫu. Giữ Main riêng để khôi phục đúng trạng thái làm việc. Không dùng Main 2025 trên SQL Server 2022. Hai instance thử nghiệm nằm trên cùng máy. Tệp .bak được Git bỏ qua nên cần đính kèm riêng khi nộp.

## Phục hồi tệp đã lưu bằng SSMS

1. Chép .bak vào thư mục Backup trên máy đích mà dịch vụ SQL Server đọc được. So sánh Get-FileHash với SHA256 trong .txt cùng tên.
2. Kết nối SSMS vào máy đích. Nhấn phải Databases → Restore Database → Device → … → Add và chọn .bak.
3. Đặt Destination Database thành tên chưa dùng, ví dụ QuanLyChuoiNhaTro_Demo13. Trong Files, chọn Relocate all files to folder và kiểm tra Restore As cho cả .mdf và .ldf đều là đường dẫn mới. Giữ tùy chọn ghi đè WITH REPLACE tắt.
4. Nhấn OK. Mở New Query trên CSDL vừa phục hồi, chạy [04_Test.sql](04_Test.sql). Khi thành công không có lỗi hoặc dòng vi phạm. Chạy thêm truy vấn dưới đây để đối chiếu với biên bản. Khi kết nối ứng dụng trên máy khác, kiểm tra lại login cấp máy chủ và tên CSDL trong cấu hình.

```sql
SELECT COUNT(*) AS invoices, SUM(total_amount) AS billed,
       (SELECT SUM(amount) FROM dbo.payments) AS payments,
       (SELECT SUM(deposit_amount) FROM dbo.contracts) AS deposits
FROM dbo.invoices;
```

Hai bản đầu đều có 120 hóa đơn, tổng 544.839.000 đồng, đã thu 495.963.400 đồng, tiền cọc 84.000.000 đồng.

## Tạo bản mới và kiểm thử tự động

Từ thư mục dự án, dùng PowerShell với tài khoản Windows có quyền backup, tạo và phục hồi CSDL trên các instance tương ứng. Nên tạm dừng ghi dữ liệu khi đối chiếu Main.

```powershell
.\database-programming\13_Sao_luu_phuc_hoi\Run.ps1
```

Thêm `-Mode Demo` hoặc `-Mode Main` để chọn một bản. Script dùng Helpers.ps1 và điền tham số cho 01–03, không F5 trực tiếp các mẫu này. Mỗi lần tạo tệp mới theo thời gian. Bản đầy đủ COPY_ONLY có CHECKSUM, qua VERIFYONLY rồi phục hồi thực sự dưới tên mới. Script chạy DBCC, so sánh dữ liệu 19 bảng theo khóa chính, ràng buộc, khóa ngoại, chỉ mục, mã SQL, quyền và thành viên role. Sau đó kiểm tra SHA256 của bản lưu, ghi biên bản, dọn CSDL thử và thư mục trung gian. Không tự động giữ CSDL phục hồi trên máy.
