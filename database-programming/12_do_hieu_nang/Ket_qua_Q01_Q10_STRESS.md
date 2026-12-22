# Kiểm tra ngưỡng 500 ms sau khi tạo chỉ mục

SQL Server Express SQLEXPRESS01, CSDL thử mới từ các script 01, 02, 05 dữ liệu STRESS của Diệp và 03–06, 08, 09 của Chiến. Bộ dữ liệu 10 cơ sở, 2.500 phòng, 5.000 khách, 24 tháng, 54.000 hóa đơn và 216.000 dòng chi tiết.

Chạy từng batch [Q01–Q10](../07_sample_queries.sql) với tham số gốc, một lần làm nóng và năm lần đo bằng Stopwatch từ ExecuteReader đến khi đọc hết và đóng reader qua kết nối cục bộ. Đơn vị ms. Không tính mở kết nối hoặc hiển thị Java. Đây là phép đo sau khi tạo index, bổ sung cho bốn phép so sánh trước/sau ở [bước 12](README.md).

| Bài | Dòng | Lần 1 | Lần 2 | Lần 3 | Lần 4 | Lần 5 |
|---|---:|---:|---:|---:|---:|---:|
| Q01 |250|9.50|9.64|8.33|7.66|9.16|
| Q02 |6|10.45|10.31|10.08|9.80|9.88|
| Q03 |120|196.91|181.73|182.28|180.06|175.19|
| Q04 |20|22.15|23.36|21.90|23.64|22.15|
| Q05 |1500|33.70|31.08|33.26|32.36|32.97|
| Q06 |0|2.68|2.34|2.45|2.63|2.22|
| Q07 |10|11.94|9.03|8.23|27.27|8.13|
| Q08 |2|0.48|0.34|0.35|0.30|0.28|
| Q09 |6|0.52|0.42|0.60|0.51|0.43|
| Q10 |120|223.33|205.57|208.81|207.34|217.88|

50/50 lượt dưới 500 ms. Q06 lọc nghiêm ngặt các cơ sở cao hơn tỷ lệ toàn chuỗi. Mỗi cơ sở có 225/250 phòng đang thuê (90%) nên không có dòng nào thỏa điều kiện. Q03 và Q05 phụ thuộc ngày máy chủ. Kết quả giới hạn ở bộ dữ liệu và tham số trên, chưa đo nhiều người dùng đồng thời.
