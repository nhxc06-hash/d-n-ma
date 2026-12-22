# Từ điển dữ liệu

Ví dụ minh họa từng trường độc lập. Tiền tính bằng VNĐ. Khóa ngoại mặc định NO ACTION khi sửa hoặc xóa.

## audit_logs

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
staff_id | bigint | NULL, → staff_users.id | Nhân viên | 1
tenant_id | bigint | NULL, → tenants.id | Khách thuê | 1
branch_id | bigint | NULL, → branches.id | Cơ sở | 1
action | varchar(50) | NOT NULL | Thao tác CREATE | CREATE
entity_name | varchar(50) | NOT NULL | Bảng tác động contracts | contracts
entity_id | bigint | NULL | Mã bản ghi tác động | 1
detail | nvarchar(max) | NULL | Nội dung nhật ký | Lập hợp đồng
created_at | datetime2(0) | NOT NULL, DEFAULT (sysdatetime()) | Thời điểm ghi | 2026-11-01

- PRIMARY KEY id
- `((staff_id IS NOT NULL AND tenant_id IS NULL OR staff_id IS NULL AND tenant_id IS NOT NULL))`

## branches

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
code | varchar(20) | NOT NULL | Mã nghiệp vụ CS1 | CS1
name | nvarchar(100) | NOT NULL | Tên hiển thị | Cầu Giấy
address | nvarchar(255) | NOT NULL | Địa chỉ | Hà Nội
phone | varchar(15) | NOT NULL | Số điện thoại | 0000000000
is_active | bit | NOT NULL, DEFAULT ((1)) | Đang hoạt động | 1

- PRIMARY KEY id
- UNIQUE code

## contract_members

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
contract_id | bigint | NOT NULL, → contracts.id | Hợp đồng | 1
tenant_id | bigint | NOT NULL, → tenants.id | Khách thuê | 1
joined_at | date | NOT NULL | Ngày vào ở | 2026-11-01
left_at | date | NULL | Ngày rời đi | 2026-11-01

- PRIMARY KEY id
- UNIQUE contract_id,tenant_id,joined_at
- `left_at IS NULL OR left_at>=joined_at`

## contract_services

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
contract_id | bigint | NOT NULL, → contracts.id | Hợp đồng | 1
service_id | bigint | NOT NULL, → services.id | Dịch vụ | 1
unit_price | decimal(18, 0) | NOT NULL | Đơn giá VNĐ | 1
quantity | int | NOT NULL, DEFAULT ((1)) | Số lượng tính tiền | 1
start_date | date | NOT NULL | Ngày bắt đầu | 2026-11-01
end_date | date | NULL | Ngày kết thúc | 2026-11-01

- PRIMARY KEY id
- `quantity>0 AND unit_price>=0 AND (end_date IS NULL OR end_date>=start_date)`

## contracts

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
contract_no | varchar(30) | NOT NULL | Số hợp đồng HD1 | HD1
room_id | bigint | NOT NULL, → rooms.id | Phòng | 1
tenant_id | bigint | NOT NULL, → tenants.id | Khách thuê | 1
start_date | date | NOT NULL | Ngày bắt đầu | 2026-11-01
end_date | date | NOT NULL | Ngày kết thúc | 2026-11-01
agreed_rent | decimal(18, 0) | NOT NULL | Giá thuê đã chốt | 1
initial_electric | decimal(10, 1) | NOT NULL, DEFAULT ((0)) | Số điện ban đầu | 1
initial_water | decimal(10, 1) | NOT NULL, DEFAULT ((0)) | Số nước ban đầu | 1
deposit_amount | decimal(18, 0) | NOT NULL, DEFAULT ((0)) | Tiền cọc | 1
deposit_deduction | decimal(18, 0) | NOT NULL, DEFAULT ((0)) | Cọc khấu trừ | 1
deduction_reason | nvarchar(255) | NULL | Lý do khấu trừ | Sửa cửa
refund_amount | decimal(18,0) | Cột tính | Cọc hoàn khi thanh lý | 3500000
terminated_at | datetime2(0) | NULL | Thời điểm thanh lý | 2026-11-01
status | varchar(20) | NOT NULL, DEFAULT ('ACTIVE') | Trạng thái nghiệp vụ | ACTIVE
created_by | bigint | NOT NULL, → staff_users.id | Nhân viên lập | 1

- PRIMARY KEY id
- UNIQUE contract_no
- UNIQUE id,room_id
- `((end_date>start_date AND deposit_amount>=(0) AND deposit_deduction>=(0) AND deposit_deduction<=deposit_amount AND agreed_rent>(0) AND (status='TERMINATED' OR status='ACTIVE')))`
- `initial_electric>=0 AND initial_water>=0`

## invoice_lines

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
invoice_id | bigint | PK, NOT NULL, → invoices.id | Hóa đơn | 1
line_no | int | PK, NOT NULL | Thứ tự dòng | 1
line_type | varchar(20) | NOT NULL | Loại phí RENT | RENT
description | nvarchar(255) | NOT NULL | Mô tả | Tiền phòng
quantity | decimal(10, 2) | NOT NULL | Số lượng tính tiền | 1
unit_price | decimal(18, 0) | NOT NULL | Đơn giá VNĐ | 1
line_amount | decimal(18,0) | Cột tính | Thành tiền làm tròn | 3500000

- PRIMARY KEY invoice_id,line_no
- `line_no>0 AND quantity>=0 AND unit_price>=0 AND (quantity>0 OR line_type IN ('ELECTRIC','ELECTRICITY','WATER'))`

## invoices

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
invoice_no | varchar(30) | NOT NULL | Mã hóa đơn INV1 | INV1
contract_id | bigint | NOT NULL, → contracts.id | Hợp đồng | 1
billing_year | int | NOT NULL | Năm tính tiền | 2026
billing_month | int | NOT NULL | Tháng tính tiền | 11
period_from | date | NOT NULL | Ngày đầu kỳ | 2026-11-01
period_to | date | NOT NULL | Ngày cuối kỳ | 2026-11-01
total_amount | decimal(18, 0) | NOT NULL, DEFAULT ((0)) | Tổng phải thu | 1
paid_amount | decimal(18, 0) | NOT NULL, DEFAULT ((0)) | Tổng đã thu | 1
status | varchar(20) | NOT NULL, DEFAULT ('UNPAID') | Trạng thái nghiệp vụ | UNPAID
issued_at | datetime2(0) | NOT NULL, DEFAULT (sysdatetime()) | Thời điểm phát hành | 2026-11-01
due_date | date | NOT NULL | Hạn nộp | 2026-11-01

- PRIMARY KEY id
- UNIQUE invoice_no
- `((paid_amount>=(0) AND paid_amount<=total_amount))`
- `((status='CANCELLED' OR status='PAID' OR status='PARTIALLY_PAID' OR status='UNPAID'))`
- `billing_year BETWEEN 2020 AND 9999 AND billing_month BETWEEN 1 AND 12 AND period_from<=period_to AND YEAR(period_from)=billing_year AND MONTH(period_from)=billing_month AND YEAR(period_to)=billing_year AND MONTH(period_to)=billing_month`

## maintenance_tickets

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
ticket_no | varchar(30) | NOT NULL | Mã sự cố SC01 | SC01
room_id | bigint | NOT NULL, → contracts.room_id, → rooms.id | Phòng | 1
contract_id | bigint | NULL, → contracts.id, → invoices.contract_id | Hợp đồng | 1
reported_by_type | varchar(15) | NOT NULL | Bên báo sự cố | STAFF
handled_by | bigint | NULL, → staff_users.id | Nhân viên xử lý | 1
category | nvarchar(50) | NOT NULL | Nhóm sự cố | Điện
title | nvarchar(150) | NOT NULL | Tiêu đề | Hỏng đèn
description | nvarchar(max) | NULL | Mô tả | Tiền phòng
repair_cost | decimal(18, 0) | NOT NULL, DEFAULT ((0)) | Chi phí sửa chữa | 1
payer_type | varchar(15) | NOT NULL, DEFAULT ('OWNER') | Bên chịu phí | TENANT
charge_method | varchar(15) | NULL | Cách thu phí | INVOICE
charged_invoice_id | bigint | NULL, → invoices.id, → invoices.id | Hóa đơn thu phí | 1
status | varchar(20) | NOT NULL, DEFAULT ('PENDING') | Trạng thái nghiệp vụ | PENDING
reported_at | datetime2(0) | NOT NULL, DEFAULT (sysdatetime()) | Thời điểm báo | 2026-11-01
resolved_at | datetime2(0) | NULL | Thời điểm xử lý xong | 2026-11-01

- PRIMARY KEY id
- UNIQUE ticket_no
- `(((reported_by_type='TENANT' OR reported_by_type='STAFF') AND (payer_type='TENANT' OR payer_type='OWNER') AND (charge_method IS NULL OR (charge_method='DEPOSIT' OR charge_method='INVOICE')) AND (status='CANCELLED' OR status='RESOLVED' OR status='IN_PROGRESS' OR status='PENDING') AND repair_cost>=(0)))`
- `(reported_by_type<>'TENANT' OR contract_id IS NOT NULL) AND (charged_invoice_id IS NULL OR (contract_id IS NOT NULL AND payer_type='TENANT' AND charge_method IS NOT NULL AND charge_method='INVOICE'))`

## meter_readings

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
contract_id | bigint | NOT NULL, → contracts.id | Hợp đồng | 1
billing_month | int | NOT NULL | Tháng tính tiền | 11
billing_year | int | NOT NULL | Năm tính tiền | 2026
elec_old | decimal(10, 1) | NOT NULL | Điện đầu kỳ | 1
elec_new | decimal(10, 1) | NOT NULL | Điện cuối kỳ | 1
water_old | decimal(10, 1) | NOT NULL | Nước đầu kỳ | 1
water_new | decimal(10, 1) | NOT NULL | Nước cuối kỳ | 1
elec_replaced_usage | decimal(10, 1) | NOT NULL, DEFAULT ((0)) | Điện đã dùng trên công tơ cũ | 1
water_replaced_usage | decimal(10, 1) | NOT NULL, DEFAULT ((0)) | Nước đã dùng trên đồng hồ cũ | 1
note | nvarchar(255) | NULL | Ghi chú | Thay đồng hồ
recorded_at | datetime2(0) | NOT NULL, DEFAULT (sysdatetime()) | Thời điểm chốt | 2026-11-01
recorded_by | bigint | NOT NULL, → staff_users.id | Người chốt | 1

- PRIMARY KEY id
- UNIQUE contract_id,billing_year,billing_month
- `((billing_month>=(1) AND billing_month<=(12) AND billing_year>=(2020) AND elec_old>=(0) AND elec_new>=elec_old AND water_old>=(0) AND water_new>=water_old AND elec_replaced_usage>=(0) AND water_replaced_usage>=(0)))`

## payments

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
receipt_no | varchar(30) | NOT NULL | Số phiếu thu PT1 | PT1
invoice_id | bigint | NOT NULL, → invoices.id | Hóa đơn | 1
amount | decimal(18, 0) | NOT NULL | Tiền thu | 1
payment_method | varchar(20) | NOT NULL | Cách thanh toán | CASH
paid_at | datetime2(0) | NOT NULL, DEFAULT (sysdatetime()) | Ngày giờ thu | 2026-11-01
received_by | bigint | NOT NULL, → staff_users.id | Người thu | 1
note | nvarchar(255) | NULL | Ghi chú | Thay đồng hồ

- PRIMARY KEY id
- UNIQUE receipt_no
- `((amount>(0)))`
- `((payment_method='TRANSFER' OR payment_method='CASH'))`

## room_rates

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
branch_id | bigint | NOT NULL, → branches.id | Cơ sở | 1
room_type_id | bigint | NOT NULL, → room_types.id | Loại phòng | 1
monthly_price | decimal(18, 0) | NOT NULL | Giá tháng | 1
valid_from | date | NOT NULL | Bắt đầu hiệu lực | 2026-11-01
valid_to | date | NULL | Hết hiệu lực (không gồm ngày này) | 2026-11-01

- PRIMARY KEY id
- `((monthly_price>(0) AND (valid_to IS NULL OR valid_to>valid_from)))`

## room_types

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
code | varchar(20) | NOT NULL | Mã nghiệp vụ CS1 | CS1
name | nvarchar(100) | NOT NULL | Tên hiển thị | Cầu Giấy
area_m2 | decimal(6, 2) | NOT NULL | Diện tích m² | 1
max_occupants | int | NOT NULL | Số người tối đa | 1
description | nvarchar(255) | NULL | Mô tả | Tiền phòng

- PRIMARY KEY id
- UNIQUE code
- `area_m2>0 AND max_occupants>0`

## rooms

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
branch_id | bigint | NOT NULL, → branches.id | Cơ sở | 1
room_type_id | bigint | NOT NULL, → room_types.id | Loại phòng | 1
room_code | varchar(20) | NOT NULL | Mã phòng P201 | P201
floor_no | int | NOT NULL | Tầng | 1
status | varchar(20) | NOT NULL, DEFAULT ('AVAILABLE') | Trạng thái nghiệp vụ | AVAILABLE

- PRIMARY KEY id
- UNIQUE branch_id,room_code
- `((status='MAINTENANCE' OR status='OCCUPIED' OR status='AVAILABLE'))`

## services

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
code | varchar(20) | NOT NULL | Mã nghiệp vụ CS1 | CS1
name | nvarchar(100) | NOT NULL | Tên hiển thị | Cầu Giấy
unit | nvarchar(30) | NOT NULL | Đơn vị tính | gói
default_price | decimal(18, 0) | NOT NULL | Giá mặc định | 1
calc_method | varchar(20) | NOT NULL | Cách tính | PER_ROOM
is_active | bit | NOT NULL, DEFAULT ((1)) | Đang hoạt động | 1

- PRIMARY KEY id
- UNIQUE code
- `(((calc_method='PER_PERSON' OR calc_method='PER_ROOM') AND default_price>=(0)))`

## staff_branches

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
staff_id | bigint | PK, NOT NULL, → staff_users.id | Nhân viên | 1
branch_id | bigint | PK, NOT NULL, → branches.id | Cơ sở | 1
assigned_at | datetime2(0) | NOT NULL, DEFAULT (sysdatetime()) | Thời điểm phân công | 2026-11-01

- PRIMARY KEY staff_id,branch_id

## staff_users

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
username | varchar(50) | NOT NULL | Tên đăng nhập | mau1
password_hash | varchar(255) | NOT NULL | Chuỗi băm mật khẩu | <giá trị băm>
full_name | nvarchar(100) | NOT NULL | Họ tên | Nguyễn An
phone | varchar(15) | NULL | Số điện thoại | 0000000000
role | varchar(20) | NOT NULL | Vai trò | ADMIN
is_active | bit | NOT NULL, DEFAULT ((1)) | Đang hoạt động | 1

- PRIMARY KEY id
- UNIQUE username
- `((role='STAFF' OR role='MANAGER' OR role='ADMIN'))`

## tenants

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
citizen_id | varchar(12) | NOT NULL | Số CCCD | 000000000001
username | varchar(50) | NULL | Tên đăng nhập | mau1
password_hash | varchar(255) | NULL | Chuỗi băm mật khẩu | <giá trị băm>
full_name | nvarchar(100) | NOT NULL | Họ tên | Nguyễn An
phone | varchar(15) | NOT NULL | Số điện thoại | 0000000000
gender | nvarchar(10) | NULL | Giới tính | Nam
dob | date | NULL | Ngày sinh | 2026-11-01
hometown | nvarchar(100) | NULL | Quê quán | Hà Nội
temp_residence_status | varchar(30) | NOT NULL, DEFAULT ('PENDING') | Trạng thái tạm trú | PENDING
is_portal_active | bit | NOT NULL, DEFAULT ((0)) | Đã mở cổng khách | 1

- PRIMARY KEY id
- UNIQUE citizen_id

## utility_rates

Cột | Kiểu | Ràng buộc | Ý nghĩa | Ví dụ
---|---|---|---|---
id | bigint | PK, NOT NULL | Mã tự tăng | 1
branch_id | bigint | NOT NULL, → branches.id | Cơ sở | 1
utility_type | varchar(15) | NOT NULL | Loại điện hoặc nước | WATER
unit_price | decimal(18, 0) | NOT NULL | Đơn giá VNĐ | 1
valid_from | date | NOT NULL | Bắt đầu hiệu lực | 2026-11-01
valid_to | date | NULL | Hết hiệu lực (không gồm ngày này) | 2026-11-01

- PRIMARY KEY id
- `((unit_price>=(0) AND (utility_type='WATER' OR utility_type='ELECTRIC') AND (valid_to IS NULL OR valid_to>valid_from)))`
- `DAY(valid_from)=1`

## Khóa bổ sung

- contracts.room_id và contracts.tenant_id duy nhất riêng từng cột khi ACTIVE.
- invoices duy nhất theo contract_id, billing_year, billing_month khi khác CANCELLED. Cặp id, contract_id là khóa duy nhất hỗ trợ FK kép.
- tenants.username duy nhất khi khác NULL.
