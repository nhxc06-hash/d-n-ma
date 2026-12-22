# Đo hiệu năng 4 chỉ mục trên SQL Server Express

Mỗi bảng contracts, invoices, payments và meter_readings có đúng 100.000 dòng. Cả bốn truy vấn trả về cùng dữ liệu trước và sau. Các kế hoạch thực thi thực tế xác nhận SQL Server tự chọn đúng bốn chỉ mục mới.

## Kết quả lần đo đầu tiên

Mỗi ô ghi trung vị trước → sau. Thời gian tính bằng mili giây. Lượt đọc logic đếm số lần truy cập trang dữ liệu trong bộ nhớ, không phải số lần đọc đĩa.

| Truy vấn | Dòng trả về | Lượt đọc logic | Giảm đọc | CPU (ms) | Thời gian (ms) |
|---|---:|---:|---:|---:|---:|
| [8.1 Hợp đồng đang thuê phòng 1](8.1_IX_Contracts_Room_Status.sql) | 1 | 5 → 3 | 40,0% | 0,059 → 0,034 | 0,059 → 0,034 |
| [8.2 Hóa đơn chưa trả tháng 11/2026](8.2_IX_Invoices_BillingPeriod.sql) | 1.667 | 1.116 → 20 | 98,2% | 8,600 → 1,404 | 8,600 → 1,404 |
| [8.3 Phiếu thu tháng 12/2026](8.3_IX_Payments_PaidAt.sql) | 1.667 | 858 → 11 | 98,7% | 8,462 → 1,247 | 8,705 → 1,247 |
| [8.4 Điện nước tháng 11/2026](8.4_IX_MeterReadings_Period.sql) | 5.000 | 1.273 → 57 | 95,5% | 10,444 → 5,120 | 10,446 → 5,120 |

## Đọc kế hoạch thực thi

Mở từng cặp .sqlplan bằng SSMS để đối chiếu.

| Bài | Trước | Sau |
|---|---|---|
| 8.1 | [Tìm theo UX_contracts_room_active rồi tra thêm khóa chính](8.1-Before.sqlplan) | [IX_Contracts_Room_Status](8.1-After.sqlplan) cung cấp đủ cột |
| 8.2 | [Clustered Index Scan](8.2-Before.sqlplan) | [Index Seek trên IX_Invoices_BillingPeriod](8.2-After.sqlplan) |
| 8.3 | [Clustered Index Scan](8.3-Before.sqlplan) | [Index Seek trên IX_Payments_PaidAt](8.3-After.sqlplan) |
| 8.4 | [Clustered Index Scan](8.4-Before.sqlplan) | [Index Seek trên IX_MeterReadings_Period](8.4-After.sqlplan) |

8.3 giảm thời gian nhiều nhất, khoảng 85,7%. 8.1 chỉ tiết kiệm hai lượt đọc vì đã có chỉ mục duy nhất theo phòng. Thời gian 8.1 rất nhỏ và dao động giữa các lần chạy nên ưu tiên so sánh lượt đọc. Kết quả chỉ áp dụng cho bốn truy vấn đọc với dữ liệu mẫu này, chưa đo chi phí ghi hoặc dung lượng chỉ mục.

## Cách đo và chạy lại

Từ thư mục dự án, chạy PowerShell với tài khoản Windows có quyền tạo và xóa CSDL thử, xem thống kê truy vấn trên SQLEXPRESS01.

```powershell
.\database-programming\12_do_hieu_nang\Run.ps1
```

1. Script dựng CSDL ChienPerf_ riêng từ 01 và 02 của database-design. Bản sinh dữ liệu 05 được điều chỉnh trong bộ nhớ để mỗi hợp đồng lấy một kỳ trong 20 tháng kết thúc vào 11/2026. Đây là mẫu đo truy vấn, không mô phỏng toàn bộ lịch sử thanh toán từng hợp đồng.
2. Kiểm tra số dòng và cập nhật thống kê FULLSCAN. Giữ nguyên khóa chính và các chỉ mục UNIQUE. Đo cả bốn truy vấn trước, áp dụng [08_indexes.sql](../08_indexes.sql) một lần rồi đo lại trên cùng dữ liệu.
3. Giữ điều kiện và cột của bài 8.1–8.4, dùng MAXDOP 1 cho cả hai lượt, không ép chỉ mục. Thu kế hoạch riêng và so sánh mọi cột kết quả theo id. Mỗi truy vấn chạy làm nóng 3 lần rồi đo 11 lần mỗi giai đoạn, lấy giá trị thứ 6 sau khi sắp tăng dần từng chỉ tiêu.
4. [88 mẫu đo](Measurements.csv) lấy từ sys.dm_exec_query_stats ngay sau từng lần chạy. Reads là last_logical_reads, CPU_us và Elapsed_us tính bằng micro giây, chia 1.000 để đổi sang ms.
5. Script dọn CSDL tạm. Chạy lại sẽ thay CSV và các kế hoạch. Sao chép chúng trước nếu cần giữ lần đo cũ. Bảng trong README ghi cố định kết quả lần đầu.
