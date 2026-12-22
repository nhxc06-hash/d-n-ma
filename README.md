# Hệ thống quản lý chuỗi nhà trọ

Ứng dụng Java Swing, JDBC và SQL Server, Java 17 trở lên.

## Chạy giao diện thử

`mvn compile exec:java -Dexec.mainClass=Main -Dexec.args=--demo`

Chế độ demo lưu dữ liệu trong bộ nhớ. Chạy không có `--demo` để dùng SQL Server.

## Cài đặt SQL Server

Tạo cơ sở dữ liệu mới tên QuanLyChuoiNhaTro. Chạy lần lượt database-design/01_cau_truc.sql, 02_bo_sung.sql, 05_du_lieu_mau.sql, sau đó các tệp 03_views.sql đến 09_permissions.sql trong database-programming. Kiểm tra tên CSDL trong các script trước khi chạy. Dữ liệu mẫu không có mật khẩu đăng nhập dùng được. Cần cấp tài khoản với giá trị PBKDF2 tương thích ứng dụng.

Đặt RENTAL_DB_URL thành chuỗi JDBC của SQL Server. Nếu dùng xác thực SQL, đặt RENTAL_DB_USER và RENTAL_DB_PASSWORD trong môi trường. Bật mã hóa TLS và cấu hình chứng chỉ tin cậy cho máy chủ. Chạy `mvn compile exec:java -Dexec.mainClass=Main`.

## Kiểm thử

Các kịch bản SQL và hướng dẫn nằm trong database-programming/11_tests và 10_Dong_thoi. Chạy trên CSDL thử nghiệm riêng. Các kết quả có sẵn trong thư mục SQL là kết quả từ bản nguồn, cần chạy lại sau tích hợp. Chế độ demo hỗ trợ kiểm thử giao diện khi chưa có SQL Server.

## Tài liệu

Thiết kế và từ điển dữ liệu nằm trong database-design. Tài liệu yêu cầu và báo cáo hiện có nằm trong docs và database-programming/20_Bao_cao_DBA.

Sau khi cài JDBC và biên dịch, tạo chủ chuỗi bằng lớp backend.InitializeAdmin trong terminal tương tác với cùng cấu hình kết nối. Chỉ chạy khi bạn có quyền quản trị CSDL.
