-- Bài 209 | T04 | Đổi giá tháng sau, giữ nguyên hóa đơn đã chốt
-- Chạy bằng Run-Step10.ps1 -Case T04 trên bản sao mới. Không F5 trên CSDL đang học.
IF DB_NAME() NOT LIKE 'ChienT10[_]%' OR SESSION_CONTEXT(N'Test10') IS NULL
    THROW 52000,N'Hãy dùng Run-Step10.ps1 để tạo môi trường thử.',1;
UPDATE dbo.utility_rates SET valid_to='20261201' WHERE branch_id=1 AND utility_type='ELECTRIC' AND valid_to IS NULL;
INSERT dbo.utility_rates(branch_id,utility_type,unit_price,valid_from) VALUES(1,'ELECTRIC',4000,'20261201');
EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;
EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231';

IF NOT EXISTS(SELECT 1 FROM dbo.invoices i JOIN dbo.invoice_lines l ON i.id=l.invoice_id
 WHERE i.contract_id=1 AND i.billing_year=2026 AND i.billing_month=11 AND l.line_type='ELECTRIC'
 AND l.unit_price=3800 AND l.line_amount=456000 AND i.total_amount=4406000)
 OR NOT EXISTS(SELECT 1 FROM dbo.invoices i JOIN dbo.invoice_lines l ON i.id=l.invoice_id
 WHERE i.contract_id=1 AND i.billing_year=2026 AND i.billing_month=12 AND l.line_type='ELECTRIC'
 AND l.unit_price=4000 AND l.line_amount=480000 AND i.total_amount=4430000)
 THROW 52004,N'Sai giá cũ hoặc giá mới.',1;

