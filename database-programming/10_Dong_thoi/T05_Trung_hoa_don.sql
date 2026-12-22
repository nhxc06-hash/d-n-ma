-- Bài 210 | T05 | Chốt tháng 11/2026 đồng thời và chốt lại sau khi đã lưu
-- Chạy bằng Run-Step10.ps1 -Case T05 trên bản sao mới. Không F5 trên CSDL đang học.
IF DB_NAME() NOT LIKE 'ChienT10[_]%' OR SESSION_CONTEXT(N'Test10') IS NULL
    THROW 52000,N'Hãy dùng Run-Step10.ps1 để tạo môi trường thử.',1;
INSERT dbo.staff_branches(staff_id,branch_id) VALUES(2,3);
DECLARE @old bigint=(SELECT id FROM dbo.invoices WHERE contract_id=3 AND billing_year=2026 AND billing_month=11);
EXEC dbo.sp_CancelInvoice @old,2;
-- @A
EXEC dbo.sp_GenerateMonthlyInvoice 3,2,'20261101','20261130';
-- @B 50121
EXEC dbo.sp_GenerateMonthlyInvoice 3,2,'20261101','20261130';
-- @CHECK
BEGIN TRY
    EXEC dbo.sp_GenerateMonthlyInvoice 3,2,'20261101','20261130';
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50121 THROW;
END CATCH;
BEGIN TRY
    INSERT dbo.invoices(invoice_no,contract_id,billing_year,billing_month,period_from,period_to,due_date)
    VALUES('T05',3,2026,11,'20261101','20261130','20261205');
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>2601 THROW;
END CATCH;
IF (SELECT COUNT(*) FROM dbo.invoices WHERE contract_id=3 AND billing_year=2026 AND billing_month=11 AND status<>'CANCELLED')<>1
 OR (SELECT COUNT(*) FROM dbo.audit_logs WHERE entity_name='invoices' AND [action]='CREATE')<>1
 THROW 52005,N'Sai số hóa đơn hoặc nhật ký.',1;

