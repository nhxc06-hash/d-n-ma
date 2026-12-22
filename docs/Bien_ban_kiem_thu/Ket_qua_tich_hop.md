# Biên bản kiểm thử tích hợp

## Kết quả ngày 22/12/2026

- SQL Server trên hai instance SQLEXPRESS và SQLEXPRESS01. Bộ cài chạy trên cơ sở dữ liệu thử mới.
- 205/205 ca SQL đạt. Xem SQL_001_205.csv.
- T01–T12 đạt. T01, T05 và T07 xác nhận chờ khóa và từ chối giao dịch xung đột. T12 kiểm tra phục hồi và đối chiếu dữ liệu. Xem T01_T12.txt.
- Phép đo 50.000 hóa đơn hoàn tất, kết quả bốn truy vấn khớp trước và sau chỉ mục. Xem database-programming/12_do_hieu_nang/Ket_qua_50k.
- Java biên dịch với JDK 21, đích Java 17. Bộ UiSelfTest đạt 32/32 trên dữ liệu giả lập.
- LiveE2ETest chạy qua đăng nhập, phân quyền cơ sở, lập hợp đồng, ghi chỉ số, chốt hóa đơn, thu hai đợt, tra cứu khách, xử lý sự cố, báo cáo và thanh lý trên SQL Server.
- SwingSmokeTest làm mới và vẽ 16 màn hình, gồm hai vai trò ở màn hình tổng quan, với dữ liệu SQL Server thật. Cửa sổ tổng quan cũng đã được mở kiểm tra trực quan.
- Bản sao lưu CSDL mẫu được kiểm tra bằng RESTORE VERIFYONLY WITH CHECKSUM. SHA-256 đi kèm gói bàn giao.

## Phạm vi

Kiểm thử giao diện tự động xác nhận khởi tạo, làm mới và vẽ màn hình. Kiểm thử đầu cuối gọi trực tiếp lớp JDBC. Các thao tác chuột và mọi tổ hợp dữ liệu trên từng hộp thoại chưa được kiểm tra thủ công đầy đủ.

## Sửa lỗi trong quá trình kiểm thử

Bật QUOTED_IDENTIFIER cho các module SQL và phiên JDBC để ghi dữ liệu có chỉ mục lọc. Bộ chọn kỳ trong giao diện dùng ngày hiện tại và cho phép đổi năm, tháng.
