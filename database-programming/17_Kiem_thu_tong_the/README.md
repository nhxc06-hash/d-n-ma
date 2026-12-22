# Bước 16–17 · Rà soát và kiểm thử SQL

Đã đối chiếu mã bài với [mục lục](../11_tests/README.md), nối lại bảng bị ngắt ở Q01, sửa tham chiếu View và hiệu năng trong [hướng dẫn Index](../11_tests/08_Indexes/Ket_qua.md), bỏ số lượng bài cũ trong hướng dẫn C1/C2. Giữ số ID lịch sử của Function và View.

## Kết quả lần chạy sau rà soát

| Nhóm | Mã bài | Đạt |
|---|---|---:|
| View | 5–14 | 10/10 |
| Function | 1–4 | 4/4 |
| Trigger | 15–31 | 17/17 |
| Stored Procedure | 32–87 | 56/56 |
| Q01–Q10 | 88–133 | 46/46 |
| Index | 134–153 | 20/20 |
| Phân quyền | 154–205 | 52/52 |
| T01–T12 | 206–217 | 12/12 |

[CSV từng bài SQL](SQL_001_205.csv) ghi mã bài, tên file, nội dung, kết quả và chi tiết khi có lỗi. 43 file kiểm thử trả về đủ 205 mã duy nhất. [Nhật ký T01–T12](T01_T12.txt) ghi cả ba lượt chờ khóa T01, T05, T07 và lần phục hồi T12 giữa SQL Server 2022 và 2025 cùng máy.

Phạm vi là tầng SQL trên DEMO. T03, T09, T10 cần đối chiếu thêm ở Service. Đây không phải lần đo STRESS hay kiểm thử giao diện.

## Chạy lại

Mở PowerShell tại thư mục có database-programming và database-design, dùng tài khoản Windows có quyền tạo, xóa CSDL thử, xem phiên chờ khóa, sao lưu và phục hồi trên hai instance theo [hướng dẫn bước 10](../10_Dong_thoi/README.md).

```powershell
.\database-programming\17_Kiem_thu_tong_the\Run-All.ps1
```

Script dựng DEMO mới trên SQLEXPRESS01, dùng kết nối riêng cho từng file SQL và kiểm tra ID, trạng thái PASS cùng giao dịch còn mở. Khi đủ 205 bài đạt, script gọi bộ T01–T12. Các CSDL tạm được dọn sau khi chạy. Hai tệp kết quả được ghi lại theo từng giai đoạn. Nếu dừng ở phần SQL thì nhật ký T cũ không đại diện cho lượt chạy mới.
