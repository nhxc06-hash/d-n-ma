# Báo cáo tổng kết hệ thống quản lý vận hành chuỗi nhà trọ

Trường Đại học Công nghệ Giao thông Vận tải · Khoa Công nghệ thông tin  
Lớp 75DCHT22 · Nhóm 2  
Giảng viên hướng dẫn Trần Đức Thắng

## 1. Tổng quan

Hệ thống quản lý tập trung phòng, khách thuê, hợp đồng, điện nước, hóa đơn, thanh toán và sự cố ở nhiều cơ sở. Mục tiêu là giảm sai lệch khi ghi chép, giữ lịch sử giá và kiểm soát quyền truy cập. Nhóm sử dụng Java Swing, JDBC và SQL Server. Phạm vi gồm các nghiệp vụ vận hành và báo cáo, chưa tích hợp thanh toán trực tuyến hay công tơ IoT.

## 2. Phân tích yêu cầu

| Vai trò | Phạm vi |
|---|---|
| A01 Chủ chuỗi | Quản lý cơ sở, nhân viên, dịch vụ và báo cáo toàn chuỗi |
| A02 Quản lý | Phòng, giá, hợp đồng, hóa đơn và báo cáo tại cơ sở được phân công |
| A03 Nhân viên | Hồ sơ khách, chỉ số, thu tiền và xử lý sự cố tại cơ sở được phân công |
| A04 Khách | Xem hợp đồng, điện nước, hóa đơn của mình và gửi hoặc hủy phiếu đủ điều kiện |

| Use Case | Thực hiện và dữ liệu |
|---|---|
| UC01 | Xác thực tài khoản, đổi mật khẩu và mở phiên theo vai trò |
| UC02 | Quản trị tài khoản và phân công qua staff_users, staff_branches |
| UC03 | Quản lý branches |
| UC04 | Quản lý rooms theo room_types |
| UC05 | Lưu lịch sử room_rates, utility_rates và danh mục services |
| UC06 | Quản lý tenants và tài khoản cổng khách |
| UC07 | Lập contracts cùng người ở ghép và dịch vụ, cập nhật phòng trong giao dịch |
| UC08 | Kiểm tra công nợ, sự cố và quyết toán cọc khi thanh lý |
| UC09 | Ghi chỉ số theo hợp đồng và kỳ, kiểm tra chỉ số trước |
| UC10 | Chốt hóa đơn và các dòng chi tiết theo giá hiệu lực |
| UC11 | Ghi phiếu thu từng phần hoặc toàn bộ |
| UC12 | Tra cứu hợp đồng, chỉ số và hóa đơn cá nhân |
| UC13 | Gửi, theo dõi và hủy phiếu PENDING của khách |
| UC14 | Tiếp nhận và hoàn tất sự cố, xác định bên chịu phí |
| UC15 | Báo cáo doanh thu, công nợ, cọc, lấp đầy, tiêu thụ và chi phí |

BR01 kiểm soát vai trò và phạm vi. BR02 bảo đảm định danh duy nhất. BR03 giới hạn phòng và người đứng tên đang thuê, sức chứa và ngày bắt đầu. BR04 kiểm tra thời hạn và tiền. BR05 ngăn chồng khoảng giá, đơn giá điện nước đổi đầu tháng. BR06 kiểm tra chỉ số và thay công tơ. BR07 giới hạn một hóa đơn hiệu lực mỗi kỳ. BR08 bảo vệ hóa đơn đã phát hành. BR09 ngăn thu vượt và cập nhật trạng thái. BR10 chỉ thanh lý khi hết nợ, cọc không phải doanh thu. BR11 chỉ thu chi phí sự cố một lần. BR12 bảo vệ lịch sử nghiệp vụ.

## 3. Thiết kế dữ liệu

Sơ đồ Mermaid chỉnh sửa được và lập luận chuẩn hóa nằm trong database-design/ERD_3NF.md. Từ điển từng cột nằm trong database-design/Tu_dien.md. Lược đồ gồm branches, room_types, rooms, room_rates, utility_rates, staff_users, staff_branches, tenants, contracts, contract_members, services, contract_services, meter_readings, invoices, invoice_lines, payments, maintenance_tickets và audit_logs.

Mỗi bảng biểu diễn một thực thể hoặc quan hệ riêng. Ví dụ mã phòng chỉ duy nhất trong một cơ sở nên khóa ứng viên là cặp branch_id và room_code. Phân công nhân viên dùng khóa ghép staff_id và branch_id. Dòng hóa đơn dùng invoice_id và line_no. Các thuộc tính không khóa phụ thuộc vào khóa ứng viên tương ứng. Giá đã thỏa thuận và giá dòng hóa đơn là dữ liệu lịch sử tại thời điểm chốt. Tổng hóa đơn và số đã thu được lưu để truy vấn nhanh, cần đối soát với các bảng chi tiết.

Khóa ngoại bảo vệ liên kết, CHECK kiểm tra miền giá trị, UNIQUE và chỉ mục lọc ngăn hợp đồng hoặc hóa đơn trùng. View phục vụ trạng thái phòng, doanh thu, công nợ, tiền cọc và cổng khách. Hàm tính chi phí điện nước và tỷ lệ lấp đầy. Trigger bảo vệ lịch sử, đồng bộ tiền thu và kiểm soát khoảng giá. Thủ tục đóng gói các thao tác nhiều bảng.

## 4. Ứng dụng và giao dịch

Giao diện Swing gọi BackendGateway. JdbcGateway xác thực phiên, kiểm tra quyền và sử dụng JDBC với tham số. SQL Server thực thi ràng buộc và các thủ tục nghiệp vụ. Mật khẩu được băm PBKDF2 với salt. Chế độ --demo dùng dữ liệu trong bộ nhớ để thử giao diện.

Khi lập hợp đồng, thủ tục khóa phòng, kiểm tra tình trạng và sức chứa, lưu hợp đồng cùng thành viên, dịch vụ và nhật ký. Khi ghi tiền, thủ tục kiểm tra dư nợ và ghi phiếu; trigger đồng bộ tổng đã thu. Khi chốt hóa đơn, thủ tục lấy chỉ số và đơn giá hiệu lực, lưu dòng và tổng tiền. Lỗi trong giao dịch dẫn đến hoàn tác.

Ví dụ tiền phòng 3.500.000 đồng, điện 120 × 3.800 đồng, nước 8 × 25.000 đồng và dịch vụ 250.000 đồng cho tổng 4.406.000 đồng. Thu 3.000.000 đồng còn nợ 1.406.000 đồng. Tiền cọc được theo dõi riêng.

Mười truy vấn Q01–Q10 nằm trong database-programming/07_sample_queries.sql và thư mục 11_tests/07_Queries, gồm trạng thái phòng, chi tiết hóa đơn, doanh thu, tiêu thụ, công nợ, lấp đầy, cọc, bảo trì, lịch sử giá và hiệu quả vận hành.

## 5. Kiểm thử và hiệu năng

Java được biên dịch với JDK 21, đích Java 17. UiSelfTest đạt 32/32 trên dữ liệu giả lập. Trên SQL Server thật, LiveE2ETest xác nhận đăng nhập, phạm vi cơ sở, lập hợp đồng, ghi chỉ số, chốt hóa đơn, thu hai đợt, cổng khách, xử lý sự cố, báo cáo và thanh lý.

Bộ kiểm thử SQL đạt 205/205 và T01–T12 đạt trên hai instance SQLEXPRESS và SQLEXPRESS01. Các ca đồng thời xác nhận giao dịch chờ khóa và từ chối thao tác xung đột. T12 phục hồi và đối chiếu bảng, khóa, chỉ mục, module và số liệu. Biên bản và dữ liệu kết quả nằm trong docs/Bien_ban_kiem_thu.

SwingSmokeTest làm mới và vẽ 16 màn hình với SQL Server. Cửa sổ tổng quan được mở để kiểm tra trực quan. Các hộp thoại chưa được kiểm tra thủ công với mọi tổ hợp dữ liệu.

Đã đo lại trên 50.000 hóa đơn tại SQLEXPRESS01. Với truy vấn 8.2, lượt đọc logic giảm từ 559 xuống 12 và thời gian trung vị từ 3,746 ms xuống 0,822 ms. Kết quả trước và sau chỉ mục khớp. Xem database-programming/12_do_hieu_nang/Ket_qua_50k để đọc số đo và kế hoạch.

## 6. Kết luận

Sản phẩm gồm lược đồ, dữ liệu mẫu, thủ tục, truy vấn, ứng dụng Swing và kịch bản kiểm thử. Các luồng chính đã được kiểm tra với SQL Server thật. Khi triển khai thực tế cần cấu hình quyền, chứng chỉ TLS và thử tải theo quy mô sử dụng. Hướng phát triển gồm tích hợp cổng thanh toán, đọc công tơ tự động và giám sát vận hành.

## Tài liệu tham khảo

Microsoft Learn, SQL Server documentation, https://learn.microsoft.com/en-us/sql/sql-server/  
Oracle, Java tutorials, https://docs.oracle.com/javase/tutorial/  
Elmasri và Navathe, Fundamentals of Database Systems, ấn bản 7.


