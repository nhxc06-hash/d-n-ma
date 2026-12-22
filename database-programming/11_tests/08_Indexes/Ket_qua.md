# Bước 8 • Kiểm thử chỉ mục

SQL Server Express SQLEXPRESS01. Cả 4 file đều đạt 5/5 bài trên mỗi bộ DEMO và STRESS. Sau khi thêm chỉ mục, 46 bài Q01–Q10 vẫn đạt trên DEMO.

## Lượt đọc trang logic trên STRESS

Mỗi số đo lấy từ STATISTICS IO của câu SELECT cuối file kiểm thử, không dùng gợi ý INDEX. Đo trên cùng bản STRESS gồm 54.000 hóa đơn, trước và sau khi thêm cả bốn chỉ mục. Mỗi trường hợp đo một lần.

| Bài | Điều kiện truy vấn | Trước | Sau |
|---|---|---:|---:|
| 8.1 | Phòng 1, hợp đồng ACTIVE | 4 | 2 |
| 8.2 | Hóa đơn UNPAID tháng 11/2026 | 595 | 11 |
| 8.3 | Phiếu thu tháng 12/2026 | 462 | 6 |
| 8.4 | Chỉ số điện nước tháng 11/2026 | 688 | 28 |

Theo bộ đếm sys.dm_db_index_usage_stats, các truy vấn mẫu 8.2–8.4 dùng Index Seek trên chỉ mục mới tương ứng. Ở 8.1, bộ đếm chưa ghi nhận việc sử dụng IX_Contracts_Room_Status sau bốn truy vấn mẫu. Sau khi chạy Q01–Q10, chỉ mục này có 2 seek và 2 scan. Không thể quy riêng mức giảm ở 8.1 cho chỉ mục mới.

## Cách kiểm tra lại

1. Dùng CSDL thử riêng, tạo cấu trúc và ràng buộc từ database-design, sinh STRESS trước khi cài trigger. Tạo các View của bước 03 và chỉnh USE trong bản sao các script cho đúng CSDL thử.
2. Bật Ctrl+M trong SSMS. Chạy khối SET STATISTICS IO ON đến SET STATISTICS IO OFF cuối từng file, xem logical reads trong Messages. Chạy thêm 07_sample_queries.sql nếu cần đối chiếu bộ đếm.
3. Chạy 08_indexes.sql. Chạy lại từng khối đo và báo cáo với cùng tham số. Chạy cả file kiểm thử để xem trạng thái PASS/FAIL.

Các bài đối chiếu dữ liệu có ép đường đọc trong bảng tạm để so sánh kết quả. Phần đo cuối file để SQL Server tự chọn kế hoạch. Logical reads đếm lượt đọc trang trong bộ nhớ. Xem [kết quả Q01–Q10 với ngưỡng 500 ms ở bước 12](../../12_do_hieu_nang/Ket_qua_Q01_Q10_STRESS.md).

