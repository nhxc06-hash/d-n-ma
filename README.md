# Hệ thống quản lý vận hành chuỗi nhà trọ

Ứng dụng Java Swing, JDBC và SQL Server cho bốn vai trò. Bản bàn giao có màn hình quản trị, vận hành và cổng khách thuê.

## Chạy trên máy Windows đã cài SQL Server

Yêu cầu JDK 17 trở lên, Windows x64 và SQL Server có TCP cổng 1433. Tài khoản Windows cần quyền truy cập cơ sở dữ liệu. Tệp `Chay_demo.cmd` dựng ứng dụng và mở màn hình đăng nhập với cơ sở dữ liệu mẫu `QuanLyNhaTro_DemoBanGiao` trên localhost:1433.

Trên máy mới, cài SQL Server Express và công cụ `sqlcmd`, bật kết nối TCP phù hợp với cấu hình máy chủ, rồi chạy PowerShell tại thư mục dự án

```powershell
.\Install-Demo.ps1
.\Run.ps1 -DemoDatabase
```

Bộ cài chỉ tạo cơ sở dữ liệu mới và dừng nếu tên đã tồn tại. Nếu máy dùng cổng khác 1433, cấu hình `RENTAL_DB_URL` rồi chạy `.\Run.ps1` và đặt `RENTAL_DEMO_LOGIN_HINT=1` nếu đang dùng cơ sở dữ liệu mẫu.

Tài khoản mẫu trên SQL Server là `demo_admin`, `demo_manager`, `demo_staff`, `demo_tenant`. Mật khẩu chung `Demo@2026!` chỉ dùng cho dữ liệu trình diễn.

## Chạy với dữ liệu khác

Cài các script theo thứ tự 01, 02, 05 dữ liệu mẫu nếu cần, sau đó 03, 04, 05 trigger, 06, 08, 09 trong thư mục database-programming. Đổi đồng nhất tên CSDL trước khi cài. Script seed yêu cầu CSDL mới.

Đặt `RENTAL_DB_URL` thành URL JDBC của máy chủ và tên CSDL. Dùng chứng chỉ TLS được tin cậy. Nếu dùng SQL Authentication, đặt thêm `RENTAL_DB_USER` và `RENTAL_DB_PASSWORD` trong môi trường. Với Windows Authentication, bộ dựng tải thư viện native Microsoft JDBC x64. Chạy `.\Run.ps1`. Lớp `backend.InitializeAdmin` hỗ trợ tạo quản trị viên qua console trong môi trường có quyền phù hợp.

Để thử giao diện trong bộ nhớ, chạy `.\Run.ps1 -DemoMemory`. Dữ liệu chế độ này mất khi đóng ứng dụng.

## Kiểm thử và bàn giao

- `src/test/java/backend/LiveE2ETest.java` kiểm tra JDBC trên CSDL riêng `QuanLyNhaTro_E2E_20261222`.
- `src/test/java/backend/SwingSmokeTest.java` làm mới và vẽ các màn hình với CSDL `QuanLyNhaTro_DemoBanGiao`.
- `database-programming/17_Kiem_thu_tong_the/Run-All.ps1` chạy 205 ca SQL và T01–T12 trên các CSDL thử tự sinh.
- Báo cáo, slide PDF và kịch bản demo nằm trong `docs/`. Biên bản kiểm thử mới nằm trong `docs/Bien_ban_kiem_thu/`.

Chạy kiểm thử giao diện và SQL mẫu bằng `.\Test.ps1`. Để kiểm thử giao dịch trên CSDL riêng, chạy `.\Install-Test.ps1` một lần rồi `.\Test.ps1 -Live`. Hai bộ SQL và hiệu năng có thể chạy bằng các script trong `database-programming/17_Kiem_thu_tong_the` và `database-programming/12_do_hieu_nang/Run-50k.ps1`. Các script này tạo và dọn CSDL thử, cần quyền SQL phù hợp.

Bản sao lưu mẫu được gửi kèm gói bàn giao riêng. Kho Git bỏ qua tệp .bak theo cấu hình .gitignore. Khi phục hồi, chọn tên CSDL mới và đường dẫn tệp dữ liệu mới trong SSMS. Kiểm tra SHA-256 đi kèm và chạy RESTORE VERIFYONLY trước khi phục hồi.

Bộ dựng tải các thư viện từ Maven Central và kiểm tra SHA-256. Không dùng tài khoản mẫu hoặc tùy chọn tin cậy chứng chỉ tự ký của chế độ demo cho môi trường thực tế.
