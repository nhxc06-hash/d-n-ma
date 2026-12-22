# Kết quả kiểm thử tích hợp

- Biên dịch Java bằng javac JDK 21 với --release 17 thành công.
- UiSelfTest chạy với MockBackendAdapter đạt 32/32.
- Kiểm tra SQL Server qua sqlcmd tới .\\SQLEXPRESS01 thất bại do không tìm thấy hoặc không truy cập được máy chủ.
- Chưa xác nhận kiểm thử JDBC, SQL và hiệu năng trên bản tích hợp. Các báo cáo SQL có sẵn trong thư mục nguồn là kết quả lịch sử.

Chạy lại bộ SQL trong database-programming/17_Kiem_thu_tong_the và các ca đồng thời trong 10_Dong_thoi trên cơ sở dữ liệu thử nghiệm. Ghi nhận máy chủ, thời điểm, kết quả và lỗi trước khi nghiệm thu.

