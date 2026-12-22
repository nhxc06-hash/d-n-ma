# Bước 10 – Kiểm thử CSDL

Mở PowerShell tại thư mục dự án chứa database-programming và database-design. Chạy cả bộ bằng dòng đầu hoặc chọn một mã bằng dòng thứ hai.

```powershell
.\database-programming\10_Dong_thoi\Run-Step10.ps1
.\database-programming\10_Dong_thoi\Run-Step10.ps1 -Case T07
```

Tra [mục lục](../11_tests/README.md) để mở từng file SQL. Không F5 trực tiếp vì PowerShell điều phối phiên, giao dịch và thay tên CSDL. C1_C2_Hai_phien.sql là bài thực hành thủ công riêng.

Máy cần SQLEXPRESS01 và thêm SQLEXPRESS cho T12. Tài khoản Windows cần quyền tạo, xóa, sao lưu, phục hồi CSDL và xem phiên chờ khóa. Mỗi bài dựng lại DEMO ChienT10_ riêng từ mã nguồn và dọn sau khi chạy. T12 cấp quyền ghi cho dịch vụ nguồn và đọc cho dịch vụ đích trong thư mục tạm, sau đó xóa bản sao và thư mục.

T01, T05, T07 chỉ đạt khi phiên B thực sự chờ khóa của A, nhận đúng lỗi sau khi A COMMIT và dữ liệu cuối đúng. T03, T09, T10 kiểm tra tại SQL Server. Phần kiểm tra đầu vào và xác thực trên Java cần kiểm thử riêng khi ứng dụng sẵn sàng.
