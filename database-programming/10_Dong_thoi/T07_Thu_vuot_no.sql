-- Bài 212 | T07 | Hai phiên cùng thu 3 triệu trên hóa đơn 4.406.000 đồng
-- Chạy bằng Run-Step10.ps1 -Case T07 trên bản sao mới. Không F5 trên CSDL đang học.
IF DB_NAME() NOT LIKE 'ChienT10[_]%' OR SESSION_CONTEXT(N'Test10') IS NULL
    THROW 52000,N'Hãy dùng Run-Step10.ps1 để tạo môi trường thử.',1;
EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;
EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231';

SELECT id AS invoice_id INTO dbo.TestInvoice FROM dbo.invoices WHERE contract_id=1 AND billing_year=2026 AND billing_month=12;
-- @A
DECLARE @a bigint=(SELECT invoice_id FROM dbo.TestInvoice);
EXEC dbo.sp_RecordPayment @a,2,3000000,'TRANSFER';
-- @B 50132
DECLARE @b bigint=(SELECT invoice_id FROM dbo.TestInvoice);
EXEC dbo.sp_RecordPayment @b,3,3000000,'CASH';
-- @CHECK
DECLARE @inv bigint=(SELECT id FROM dbo.invoices WHERE contract_id=1 AND billing_year=2026 AND billing_month=12);
BEGIN TRY
    EXEC dbo.sp_RecordPayment @inv,3,1406001,'CASH';
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50132 THROW;
END CATCH;
IF NOT EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@inv AND total_amount-paid_amount=1406000 AND status='PARTIALLY_PAID')
 OR (SELECT COUNT(*) FROM dbo.payments WHERE invoice_id=@inv)<>1
 OR (SELECT COUNT(*) FROM dbo.audit_logs WHERE entity_name='payments')<>1
 THROW 52007,N'Giao dịch bị từ chối vẫn để lại dữ liệu.',1;

