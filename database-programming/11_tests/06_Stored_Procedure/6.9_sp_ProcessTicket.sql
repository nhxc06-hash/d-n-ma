-- Bước 6.9 | Xử lý sự cố | dbo.sp_ProcessTicket
-- Bài 78–83 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
-- BƯỚC 6.9 | dbo.sp_ProcessTicket | Bài 78–83
-- Chạy riêng từ tiêu đề đến GO. Dùng bộ DEMO gốc, mọi ca đều ROLLBACK.
-- ==========================================================
USE QuanLyChuoiNhaTro;
IF DB_NAME()<>N'QuanLyChuoiNhaTro' OR @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0
    THROW 51900,N'Mở tab riêng và chọn đúng CSDL.',1;
SET NOCOUNT ON;
DECLARE @results TABLE(n int, title nvarchar(150), expected int, actual int, note nvarchar(4000));
DECLARE @inv bigint,@inv2 bigint,@ticket bigint,@err int,@msg nvarchar(4000),@last bigint;

-- Bài 78 | Phòng trống, nhân viên lập, chủ trọ chịu phí
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_ProcessTicket 3,'CREATE',@ticket OUTPUT,@room_id=25,@category=N'Nước',@title=N'Rò nước';
    EXEC dbo.sp_ProcessTicket 3,'ACCEPT',@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'RESOLVE',@ticket OUTPUT,@repair_cost=60000;
    IF NOT (EXISTS(SELECT 1 FROM dbo.maintenance_tickets WHERE id=@ticket AND status='RESOLVED' AND contract_id IS NULL AND handled_by=3 AND repair_cost=60000 AND payer_type='OWNER'))
        THROW 51909,N'Kết quả nghiệp vụ sai.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.audit_logs WHERE id>@last AND branch_id=1 AND [action]='RESOLVE' AND entity_name='maintenance_tickets')
        THROW 51910,N'Thiếu nhật ký nghiệp vụ.',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(78,N'Phòng trống, nhân viên lập, chủ trọ chịu phí',0,@err,@msg);

-- Bài 79 | Không thu khách ở phòng trống
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_ProcessTicket 3,'CREATE',@ticket OUTPUT,@room_id=25,@category=N'Nước',@title=N'Rò nước';
    EXEC dbo.sp_ProcessTicket 3,'ACCEPT',@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'RESOLVE',@ticket OUTPUT,@repair_cost=90000,@payer_type='TENANT',@charge_method='INVOICE';
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(79,N'Không thu khách ở phòng trống',50154,@err,@msg);

-- Bài 80 | Không tiếp nhận hai lần
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_CreateTenantTicket 1,1,N'Điện',N'Hỏng đèn',NULL,@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'ACCEPT',@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'ACCEPT',@ticket OUTPUT;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(80,N'Không tiếp nhận hai lần',50152,@err,@msg);

-- Bài 81 | Không nhập phí âm
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_CreateTenantTicket 1,1,N'Điện',N'Hỏng đèn',NULL,@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'ACCEPT',@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'RESOLVE',@ticket OUTPUT,@repair_cost=-1,@payer_type='TENANT',@charge_method='INVOICE';
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(81,N'Không nhập phí âm',50153,@err,@msg);

-- Bài 82 | Không ghi đè phiếu đã xử lý
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_CreateTenantTicket 1,1,N'Điện',N'Hỏng đèn',NULL,@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'ACCEPT',@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'RESOLVE',@ticket OUTPUT,@repair_cost=90000,@payer_type='TENANT',@charge_method='INVOICE';
    EXEC dbo.sp_ProcessTicket 3,'RESOLVE',@ticket OUTPUT,@repair_cost=90000,@payer_type='TENANT',@charge_method='INVOICE';
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(82,N'Không ghi đè phiếu đã xử lý',50155,@err,@msg);

-- Bài 83 | Khách chịu phí phải có cách thu
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_CreateTenantTicket 1,1,N'Điện',N'Hỏng đèn',NULL,@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'ACCEPT',@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'RESOLVE',@ticket OUTPUT,@repair_cost=90000,@payer_type='TENANT',@charge_method=NULL;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(83,N'Khách chịu phí phải có cách thu',50154,@err,@msg);

SELECT n AS Bai,'6.9' AS Buoc,N'Stored Procedure' AS Loai,N'sp_ProcessTicket' AS DoiTuong,
    title AS BaiThu,expected AS MaMongDoi,actual AS MaThucTe,
    CASE WHEN expected=actual THEN 'PASS' ELSE 'FAIL' END AS KetQua,note AS ThongBao
FROM @results ORDER BY n;
GO
