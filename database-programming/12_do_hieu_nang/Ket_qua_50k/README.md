# Đo hiệu năng trên 50.000 hóa đơn

Ngày 22/12/2026, SQL Server Express SQLEXPRESS01. CSDL thử có 50.000 hợp đồng, 50.000 hóa đơn, 50.001 phiếu thu và 50.000 bản ghi chỉ số. Chạy 3 lượt làm nóng và 11 lượt đo cho mỗi truy vấn, so sánh kết quả trước và sau chỉ mục.

| Truy vấn | Lượt đọc logic trước → sau | Trung vị thời gian ms trước → sau |
|---|---:|---:|
| 8.1 | 5 → 3 | 0,032 → 0,029 |
| 8.2 | 559 → 12 | 3,746 → 0,822 |
| 8.3 | 428 → 7 | 4,678 → 0,629 |
| 8.4 | 637 → 31 | 5,110 → 2,302 |

Kết quả truy vấn trước và sau khớp. Các tệp sqlplan chứa kế hoạch thực thi; Measurements.csv chứa 88 lần đo. Thời gian phụ thuộc phần cứng và tải máy chủ.

Chạy lại từ thư mục dự án bằng `database-programming/12_do_hieu_nang/Run-50k.ps1`. Script tạo và dọn CSDL thử riêng trên SQLEXPRESS01, cần quyền quản trị phù hợp.
