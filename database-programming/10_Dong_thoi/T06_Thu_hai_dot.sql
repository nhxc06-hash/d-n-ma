-- Bài 211 | T06 | Thu 3.000.000 rồi 1.406.000 đồng
-- Chạy bằng Run-Step10.ps1 -Case T06 trên bản sao mới. Không F5 trên CSDL đang học.
IF DB_NAME() NOT LIKE 'ChienT10[_]%' OR SESSION_CONTEXT(N'Test10') IS NULL
    THROW 52000,N'Hãy dùng Run-Step10.ps1 để tạo môi trường thử.',1;
EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;
EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231';
DECLARE @inv bigint=(SELECT id FROM dbo.invoices WHERE contract_id=1 AND billing_year=2026 AND billing_month=12);
IF NOT EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@inv AND status='UNPAID' AND total_amount=4406000 AND paid_amount=0)
 THROW 52006,N'Sai số dư ban đầu.',1;
EXEC dbo.sp_RecordPayment @inv,3,3000000,'TRANSFER';
IF NOT EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@inv AND status='PARTIALLY_PAID' AND paid_amount=3000000)
 THROW 52006,N'Sai đợt 1.',1;
EXEC dbo.sp_RecordPayment @inv,2,1406000,'CASH';
IF NOT EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@inv AND status='PAID' AND paid_amount=4406000)
 OR (SELECT COUNT(*) FROM dbo.payments WHERE invoice_id=@inv)<>2
 OR (SELECT SUM(amount) FROM dbo.payments WHERE invoice_id=@inv)<>4406000
 THROW 52006,N'Không khớp hai phiếu thu.',1;

