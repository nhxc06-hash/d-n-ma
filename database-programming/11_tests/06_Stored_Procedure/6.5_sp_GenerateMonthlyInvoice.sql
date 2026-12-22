-- Bước 6.5 | Chốt hóa đơn | dbo.sp_GenerateMonthlyInvoice
-- Bài 61–66 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
-- BƯỚC 6.5 | dbo.sp_GenerateMonthlyInvoice | Bài 61–66
-- Chạy riêng từ tiêu đề đến GO. Dùng bộ DEMO gốc, mọi ca đều ROLLBACK.
-- ==========================================================
USE QuanLyChuoiNhaTro;
IF DB_NAME()<>N'QuanLyChuoiNhaTro' OR @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0
    THROW 51900,N'Mở tab riêng và chọn đúng CSDL.',1;
SET NOCOUNT ON;
DECLARE @results TABLE(n int, title nvarchar(150), expected int, actual int, note nvarchar(4000));
DECLARE @inv bigint,@inv2 bigint,@ticket bigint,@err int,@msg nvarchar(4000),@last bigint;

-- Bài 61 | Đủ tháng, 4.406.000 đồng, hạn 5 ngày
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;
    EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231',@inv OUTPUT;
    IF NOT (EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@inv AND total_amount=4406000 AND due_date=DATEADD(day,5,CONVERT(date,issued_at))) AND (SELECT SUM(line_amount) FROM dbo.invoice_lines WHERE invoice_id=@inv)=4406000)
        THROW 51909,N'Kết quả nghiệp vụ sai.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.audit_logs WHERE id>@last AND branch_id=1 AND [action]='CREATE' AND entity_name='invoices')
        THROW 51910,N'Thiếu nhật ký nghiệp vụ.',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(61,N'Đủ tháng, 4.406.000 đồng, hạn 5 ngày',0,@err,@msg);

-- Bài 62 | Tháng lẻ 16/30 và không tiêu thụ điện nước
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2027,4,600,40;
    EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20270415','20270430',@inv OUTPUT;
    IF NOT (EXISTS(SELECT 1 FROM dbo.invoice_lines WHERE invoice_id=@inv AND line_type='RENT' AND line_amount=1866667) AND EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@inv AND total_amount=2116667))
        THROW 51909,N'Kết quả nghiệp vụ sai.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.audit_logs WHERE id>@last AND branch_id=1 AND [action]='CREATE' AND entity_name='invoices')
        THROW 51910,N'Thiếu nhật ký nghiệp vụ.',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(62,N'Tháng lẻ 16/30 và không tiêu thụ điện nước',0,@err,@msg);

-- Bài 63 | Chưa có chỉ số
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231',@inv OUTPUT;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(63,N'Chưa có chỉ số',50122,@err,@msg);

-- Bài 64 | Chống chốt hai lần
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;
    EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231',@inv OUTPUT;
    EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231',@inv OUTPUT;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(64,N'Chống chốt hai lần',50121,@err,@msg);

-- Bài 65 | Nhân viên không có quyền chốt
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;
    EXEC dbo.sp_GenerateMonthlyInvoice 1,3,'20261201','20261231',@inv OUTPUT;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(65,N'Nhân viên không có quyền chốt',50100,@err,@msg);

-- Bài 66 | Phụ thu chỉ lên một hóa đơn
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
    EXEC dbo.sp_RecordMeterReading 1,3,2027,1,840,56;
    EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20270101','20270131',@inv2 OUTPUT;
    IF NOT (EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@inv AND total_amount=4496000) AND EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@inv2 AND total_amount=4406000))
        THROW 51909,N'Kết quả nghiệp vụ sai.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.audit_logs WHERE id>@last AND branch_id=1 AND [action]='CREATE' AND entity_name='invoices')
        THROW 51910,N'Thiếu nhật ký nghiệp vụ.',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(66,N'Phụ thu chỉ lên một hóa đơn',0,@err,@msg);

SELECT n AS Bai,'6.5' AS Buoc,N'Stored Procedure' AS Loai,N'sp_GenerateMonthlyInvoice' AS DoiTuong,
    title AS BaiThu,expected AS MaMongDoi,actual AS MaThucTe,
    CASE WHEN expected=actual THEN 'PASS' ELSE 'FAIL' END AS KetQua,note AS ThongBao
FROM @results ORDER BY n;
GO
