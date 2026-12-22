-- Bước 6.8 | Khách hủy phiếu | dbo.sp_CancelTenantTicket
-- Bài 75–77 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
-- BƯỚC 6.8 | dbo.sp_CancelTenantTicket | Bài 75–77
-- Chạy riêng từ tiêu đề đến GO. Dùng bộ DEMO gốc, mọi ca đều ROLLBACK.
-- ==========================================================
USE QuanLyChuoiNhaTro;
IF DB_NAME()<>N'QuanLyChuoiNhaTro' OR @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0
    THROW 51900,N'Mở tab riêng và chọn đúng CSDL.',1;
SET NOCOUNT ON;
DECLARE @results TABLE(n int, title nvarchar(150), expected int, actual int, note nvarchar(4000));
DECLARE @inv bigint,@inv2 bigint,@ticket bigint,@err int,@msg nvarchar(4000),@last bigint;

-- Bài 75 | Hủy phiếu PENDING của mình
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_CreateTenantTicket 1,1,N'Điện',N'Hỏng đèn',NULL,@ticket OUTPUT;
    EXEC dbo.sp_CancelTenantTicket @ticket,1;
    IF NOT (EXISTS(SELECT 1 FROM dbo.maintenance_tickets WHERE id=@ticket AND status='CANCELLED'))
        THROW 51909,N'Kết quả nghiệp vụ sai.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.audit_logs WHERE id>@last AND branch_id=1 AND [action]='CANCEL' AND entity_name='maintenance_tickets')
        THROW 51910,N'Thiếu nhật ký nghiệp vụ.',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(75,N'Hủy phiếu PENDING của mình',0,@err,@msg);

-- Bài 76 | Hủy phiếu của người khác
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_CreateTenantTicket 1,1,N'Điện',N'Hỏng đèn',NULL,@ticket OUTPUT;
    EXEC dbo.sp_CancelTenantTicket @ticket,2;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(76,N'Hủy phiếu của người khác',50140,@err,@msg);

-- Bài 77 | Không hủy sau tiếp nhận
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_CreateTenantTicket 1,1,N'Điện',N'Hỏng đèn',NULL,@ticket OUTPUT;
    EXEC dbo.sp_ProcessTicket 3,'ACCEPT',@ticket OUTPUT;
    EXEC dbo.sp_CancelTenantTicket @ticket,1;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(77,N'Không hủy sau tiếp nhận',50142,@err,@msg);

SELECT n AS Bai,'6.8' AS Buoc,N'Stored Procedure' AS Loai,N'sp_CancelTenantTicket' AS DoiTuong,
    title AS BaiThu,expected AS MaMongDoi,actual AS MaThucTe,
    CASE WHEN expected=actual THEN 'PASS' ELSE 'FAIL' END AS KetQua,note AS ThongBao
FROM @results ORDER BY n;
GO
