-- Bước 6.10 | Hủy hóa đơn | dbo.sp_CancelInvoice
-- Bài 84–87 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
-- BƯỚC 6.10 | dbo.sp_CancelInvoice | Bài 84–87
-- Chạy riêng từ tiêu đề đến GO. Dùng bộ DEMO gốc, mọi ca đều ROLLBACK.
-- ==========================================================
USE QuanLyChuoiNhaTro;
IF DB_NAME()<>N'QuanLyChuoiNhaTro' OR @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0
    THROW 51900,N'Mở tab riêng và chọn đúng CSDL.',1;
SET NOCOUNT ON;
DECLARE @results TABLE(n int, title nvarchar(150), expected int, actual int, note nvarchar(4000));
DECLARE @inv bigint,@inv2 bigint,@ticket bigint,@err int,@msg nvarchar(4000),@last bigint;

-- Bài 84 | Hủy, gỡ phí và lập lại đúng một lần
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_CreateTenantTicket 1,1,N'Điện',N'Hỏng đèn',NULL,@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'ACCEPT',@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'RESOLVE',@ticket OUTPUT,@repair_cost=90000,@payer_type='TENANT',@charge_method='INVOICE';
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;
    EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231',@inv OUTPUT;
    EXEC dbo.sp_CancelInvoice @inv,2,N'Sai kỳ';
    IF EXISTS(SELECT 1 FROM dbo.maintenance_tickets WHERE id=@ticket AND charged_invoice_id IS NOT NULL) THROW 51908,N'Chưa gỡ phí',1;
    EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231',@inv2 OUTPUT;
    IF NOT (EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@inv AND status='CANCELLED') AND EXISTS(SELECT 1 FROM dbo.maintenance_tickets WHERE id=@ticket AND charged_invoice_id=@inv2) AND EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@inv2 AND total_amount=4496000))
        THROW 51909,N'Kết quả nghiệp vụ sai.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.audit_logs WHERE id>@last AND branch_id=1 AND [action]='CANCEL' AND entity_name='invoices')
        THROW 51910,N'Thiếu nhật ký nghiệp vụ.',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(84,N'Hủy, gỡ phí và lập lại đúng một lần',0,@err,@msg);

-- Bài 85 | Chặn hủy khi đã thu một phần
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;
    EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231',@inv OUTPUT;
    EXEC dbo.sp_RecordPayment @inv,3,3000000,'TRANSFER';
    EXEC dbo.sp_CancelInvoice @inv,2;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(85,N'Chặn hủy khi đã thu một phần',50160,@err,@msg);

-- Bài 86 | Không hủy hóa đơn đã thu đủ
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    SELECT @inv=id FROM dbo.invoices WHERE contract_id=1 AND billing_year=2026 AND billing_month=11;
    EXEC dbo.sp_CancelInvoice @inv,2;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(86,N'Không hủy hóa đơn đã thu đủ',50160,@err,@msg);

-- Bài 87 | Không thu hóa đơn đã hủy
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;
    EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231',@inv OUTPUT;
    EXEC dbo.sp_CancelInvoice @inv,2;
    EXEC dbo.sp_RecordPayment @inv,3,3000000,'TRANSFER';
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(87,N'Không thu hóa đơn đã hủy',50131,@err,@msg);

SELECT n AS Bai,'6.10' AS Buoc,N'Stored Procedure' AS Loai,N'sp_CancelInvoice' AS DoiTuong,
    title AS BaiThu,expected AS MaMongDoi,actual AS MaThucTe,
    CASE WHEN expected=actual THEN 'PASS' ELSE 'FAIL' END AS KetQua,note AS ThongBao
FROM @results ORDER BY n;
GO
