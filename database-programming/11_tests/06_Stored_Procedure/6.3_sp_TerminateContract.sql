-- Bước 6.3 | Thanh lý hợp đồng | dbo.sp_TerminateContract
-- Bài 47–52 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
-- BƯỚC 6.3 | dbo.sp_TerminateContract | Bài 47–52
-- Chạy riêng từ tiêu đề đến GO. Dùng bộ DEMO gốc, mọi ca đều ROLLBACK.
-- ==========================================================
USE QuanLyChuoiNhaTro;
IF DB_NAME()<>N'QuanLyChuoiNhaTro' OR @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0
    THROW 51900,N'Mở tab riêng và chọn đúng CSDL.',1;
SET NOCOUNT ON;
DECLARE @results TABLE(n int, title nvarchar(150), expected int, actual int, note nvarchar(4000));
DECLARE @inv bigint,@inv2 bigint,@ticket bigint,@err int,@msg nvarchar(4000),@last bigint;

-- Bài 47 | Hoàn cọc, trả phòng, đóng dịch vụ và giữ lịch sử
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_TerminateContract 4,2,'20261130';
    IF NOT (EXISTS(SELECT 1 FROM dbo.contracts WHERE id=4 AND status='TERMINATED' AND refund_amount=3500000) AND EXISTS(SELECT 1 FROM dbo.rooms WHERE id=4 AND status='AVAILABLE') AND EXISTS(SELECT 1 FROM dbo.contract_services WHERE contract_id=4 AND end_date='20261130'))
        THROW 51909,N'Kết quả nghiệp vụ sai.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.audit_logs WHERE id>@last AND branch_id=1 AND [action]='TERMINATE' AND entity_name='contracts')
        THROW 51910,N'Thiếu nhật ký nghiệp vụ.',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(47,N'Hoàn cọc, trả phòng, đóng dịch vụ và giữ lịch sử',0,@err,@msg);

-- Bài 48 | Còn nợ chưa được trả phòng
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;
    EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231',@inv OUTPUT;
    EXEC dbo.sp_TerminateContract 1,2,'20261201';
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(48,N'Còn nợ chưa được trả phòng',50103,@err,@msg);

-- Bài 49 | Còn phiếu đang chờ
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_TerminateContract 1,2,'20261130';
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(49,N'Còn phiếu đang chờ',50104,@err,@msg);

-- Bài 50 | Trừ vượt tiền cọc
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_TerminateContract 4,2,'20261130',4000000,N'Phí';
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(50,N'Trừ vượt tiền cọc',50105,@err,@msg);

-- Bài 51 | Chuyển phí chờ hóa đơn sang cọc đúng một lần
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    SELECT @ticket=id FROM dbo.maintenance_tickets WHERE ticket_no='SC01';
    EXEC dbo.sp_ProcessTicket 3,'ACCEPT',@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'RESOLVE',@ticket OUTPUT,@repair_cost=90000,@payer_type='TENANT',@charge_method='INVOICE';
    EXEC dbo.sp_TerminateContract 1,2,'20261201',90000,N'Thay đèn';
    IF NOT (EXISTS(SELECT 1 FROM dbo.contracts WHERE id=1 AND refund_amount=3410000) AND EXISTS(SELECT 1 FROM dbo.maintenance_tickets WHERE id=@ticket AND charge_method='DEPOSIT') AND EXISTS(SELECT 1 FROM dbo.contract_members WHERE contract_id=1 AND left_at='20261201'))
        THROW 51909,N'Kết quả nghiệp vụ sai.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.audit_logs WHERE id>@last AND branch_id=1 AND [action]='TERMINATE' AND entity_name='contracts')
        THROW 51910,N'Thiếu nhật ký nghiệp vụ.',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(51,N'Chuyển phí chờ hóa đơn sang cọc đúng một lần',0,@err,@msg);

-- Bài 52 | Thiếu khấu trừ phí sự cố
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    SELECT @ticket=id FROM dbo.maintenance_tickets WHERE ticket_no='SC01';
    EXEC dbo.sp_ProcessTicket 3,'ACCEPT',@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'RESOLVE',@ticket OUTPUT,@repair_cost=90000,@payer_type='TENANT',@charge_method='INVOICE';
    EXEC dbo.sp_TerminateContract 1,2,'20261201';
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(52,N'Thiếu khấu trừ phí sự cố',50105,@err,@msg);

SELECT n AS Bai,'6.3' AS Buoc,N'Stored Procedure' AS Loai,N'sp_TerminateContract' AS DoiTuong,
    title AS BaiThu,expected AS MaMongDoi,actual AS MaThucTe,
    CASE WHEN expected=actual THEN 'PASS' ELSE 'FAIL' END AS KetQua,note AS ThongBao
FROM @results ORDER BY n;
GO
