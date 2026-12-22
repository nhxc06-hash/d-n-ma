# Sơ đồ logic

```mermaid
erDiagram
    branches |o--o{ audit_logs : "branch_id"
    staff_users |o--o{ audit_logs : "staff_id"
    tenants |o--o{ audit_logs : "tenant_id"
    contracts ||--o{ contract_members : "contract_id"
    tenants ||--o{ contract_members : "tenant_id"
    contracts ||--o{ contract_services : "contract_id"
    services ||--o{ contract_services : "service_id"
    rooms ||--o{ contracts : "room_id"
    staff_users ||--o{ contracts : "created_by"
    tenants ||--o{ contracts : "tenant_id"
    invoices ||--o{ invoice_lines : "invoice_id"
    contracts ||--o{ invoices : "contract_id"
    contracts |o--o{ maintenance_tickets : "contract_id, room_id"
    invoices |o--o{ maintenance_tickets : "charged_invoice_id"
    rooms ||--o{ maintenance_tickets : "room_id"
    staff_users |o--o{ maintenance_tickets : "handled_by"
    invoices |o--o{ maintenance_tickets : "charged_invoice_id, contract_id"
    contracts ||--o{ meter_readings : "contract_id"
    staff_users ||--o{ meter_readings : "recorded_by"
    invoices ||--o{ payments : "invoice_id"
    staff_users ||--o{ payments : "received_by"
    branches ||--o{ room_rates : "branch_id"
    room_types ||--o{ room_rates : "room_type_id"
    branches ||--o{ rooms : "branch_id"
    room_types ||--o{ rooms : "room_type_id"
    branches ||--o{ staff_branches : "branch_id"
    staff_users ||--o{ staff_branches : "staff_id"
    branches ||--o{ utility_rates : "branch_id"
```

## Mô hình khái niệm

```mermaid
erDiagram
    CO_SO ||--o{ PHONG : co
    LOAI_PHONG ||--o{ PHONG : phan_loai
    NHAN_VIEN }o--o{ CO_SO : phan_cong
    PHONG ||--o{ HOP_DONG : lich_su
    KHACH ||--o{ HOP_DONG : dai_dien
    KHACH }o--o{ HOP_DONG : o_ghep
    HOP_DONG }o--o{ DICH_VU : dang_ky
    HOP_DONG ||--o{ CHI_SO : ghi
    HOP_DONG ||--o{ HOA_DON : phat_hanh
    HOA_DON ||--|{ DONG_HOA_DON : gom
    HOA_DON ||--o{ PHIEU_THU : thanh_toan
    PHONG ||--o{ SU_CO : phat_sinh
    PHONG |o--o| KHACH : dai_dien_hien_tai
```

Quan hệ phòng và khách đại diện hiện tại là 0..1 ở hai đầu, suy ra từ hai chỉ mục duy nhất lọc ACTIVE. Lịch sử hợp đồng vẫn là 1–N. Dòng hóa đơn là thực thể yếu, số dòng chỉ định danh trong một hóa đơn. Ở mức vật lý, hóa đơn có thể tạm thời chưa có dòng trong giao dịch tạo mới. Hai đường liên kết đến hợp đồng và hóa đơn của phiếu sự cố phản ánh các khóa kép kiểm tra khớp phòng và chủ hợp đồng. Cột staff_id và tenant_id trong nhật ký loại trừ nhau và bắt buộc có một bên.

## Chứng minh 3NF theo phụ thuộc hàm

Xét thuộc tính nguyên tử, không lưu danh sách trong một cột. Với từng bảng dưới đây, mỗi phụ thuộc hàm không tầm thường được nêu đều có vế trái là khóa ứng viên. Do đó các bảng này đạt 3NF theo các quy tắc đã xác định.

| Bảng | Phụ thuộc hàm và lập luận |
|---|---|
| branches | id → code, name, address, phone, is_active. code → id vì mã duy nhất và bắt buộc. Tên, địa chỉ và điện thoại không được giả định duy nhất. |
| rooms | id → branch_id, room_code, room_type_id, floor_no, status. (branch_id, room_code) → id. Mã phòng riêng lẻ có thể lặp ở hai cơ sở. Diện tích và sức chứa nằm ở room_types. |
| staff_branches | (staff_id, branch_id) → assigned_at. Mỗi người có thể được phân công nhiều cơ sở vào các thời điểm khác nhau. Mỗi cơ sở có nhiều nhân viên, nên không thành phần riêng lẻ nào xác định thời điểm phân công. |
| meter_readings | id → toàn bộ thuộc tính còn lại. (contract_id, billing_year, billing_month) → id nhờ UNIQUE và NOT NULL. Thiếu bất kỳ thành phần nào cũng có thể gặp nhiều kỳ hoặc nhiều hợp đồng. Không lặp lại phòng và cơ sở. |
| room_types | id → code, name, area_m2, max_occupants, description. code → id. Không suy sức chứa từ diện tích vì hai loại có thể cùng diện tích nhưng khác quy định. |

## Dữ liệu dẫn xuất và kiểm soát nhất quán

- invoices.total_amount lấy từ tổng line_amount. paid_amount lấy từ tổng payments.amount. Bộ mẫu đối soát cả hai trước COMMIT. Khi vận hành, thủ tục chốt hóa đơn và trigger thu tiền của DBA phải duy trì các tổng này.
- maintenance_tickets.room_id cần thiết cho phòng trống. Khi có hợp đồng, FK kép xác nhận đúng phòng. Khi có hóa đơn thu phí, FK kép thứ hai xác nhận cùng hợp đồng.
- refund_amount và line_amount là cột tính của SQL Server. Giá trên hợp đồng, dòng hóa đơn và chỉ số đầu kỳ là số liệu lịch sử. Không cập nhật ngược khi giá mới có hiệu lực.
- Các FK mặc định NO ACTION cho DELETE và UPDATE. Mã định danh cần ổn định và lịch sử phải được giữ. FK không chặn xóa bản ghi không có bảng con, nên BR12 vẫn cần quyền và trigger của DBA.
