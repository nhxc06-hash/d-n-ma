-- Bước 9.3 | QLNT_A03_STAFF | Bài 179–191
-- F5 trong tab riêng với quyền DBA trên DEMO. Không cần tạo tài khoản trước.
-- Mỗi ca dùng user WITHOUT LOGIN trong giao dịch. ROLLBACK có thể làm nhảy số ID.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT OFF;
IF DB_NAME()<>N'QuanLyChuoiNhaTro' OR @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0
    THROW 50991,N'Mở tab riêng và chọn đúng CSDL.',1;
IF USER_ID('Test09_A03_STAFF') IS NOT NULL OR DATABASE_PRINCIPAL_ID('QLNT_A03_STAFF') IS NULL
    THROW 50992,N'Kiểm tra tên user thử và cài file 09 trước.',1;
CREATE USER [Test09_A03_STAFF] WITHOUT LOGIN;
DECLARE @tests TABLE(bai int,ten nvarchar(160),mong_doi int,thuc_te int,ghi_chu nvarchar(4000));
DECLARE @err int,@msg nvarchar(4000),@sid varbinary(85),@original int=USER_ID();

-- Bài 179 | Phòng và hóa đơn chỉ thuộc cơ sở 1
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A03_STAFF ADD MEMBER [Test09_A03_STAFF];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A03_STAFF';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,3);
    
    EXECUTE AS USER = 'Test09_A03_STAFF';
    EXEC sys.sp_executesql N'IF NOT ((SELECT COUNT(*) FROM qlnt.Rooms)=10) THROW 50990,N''Sai kết quả phân quyền.'',1; IF NOT ((SELECT COUNT(*) FROM qlnt.Invoices)=40) THROW 50990,N''Sai kết quả phân quyền.'',1; IF NOT (NOT EXISTS(SELECT 1 FROM qlnt.Invoices WHERE contract_id=2)) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(179,N'Phòng và hóa đơn chỉ thuộc cơ sở 1',0,@err,@msg);

-- Bài 180 | Ghi chỉ số theo đúng mã nhân viên
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A03_STAFF ADD MEMBER [Test09_A03_STAFF];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A03_STAFF';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,3);
    
    EXECUTE AS USER = 'Test09_A03_STAFF';
    EXEC sys.sp_executesql N'EXEC qlnt.sp_RecordMeterReading 1,2026,12,720,48; IF NOT (EXISTS(SELECT 1 FROM qlnt.MeterReadings WHERE contract_id=1 AND billing_month=12 AND recorded_by=3)) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(180,N'Ghi chỉ số theo đúng mã nhân viên',0,@err,@msg);

-- Bài 181 | Chặn ghi chỉ số ngoài cơ sở
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A03_STAFF ADD MEMBER [Test09_A03_STAFF];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A03_STAFF';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,3);
    
    EXECUTE AS USER = 'Test09_A03_STAFF';
    EXEC sys.sp_executesql N'EXEC qlnt.sp_RecordMeterReading 2,2026,12,730,50;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(181,N'Chặn ghi chỉ số ngoài cơ sở',50100,@err,@msg);

-- Bài 182 | Tiếp nhận sự cố
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A03_STAFF ADD MEMBER [Test09_A03_STAFF];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A03_STAFF';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,3);
    
    EXECUTE AS USER = 'Test09_A03_STAFF';
    EXEC sys.sp_executesql N'DECLARE @ticket bigint=(SELECT id FROM qlnt.Tickets WHERE ticket_no=''SC01''); EXEC qlnt.sp_ProcessTicket ''ACCEPT'',@ticket OUTPUT; IF NOT (EXISTS(SELECT 1 FROM qlnt.Tickets WHERE id=@ticket AND handled_by=3 AND status=''IN_PROGRESS'')) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(182,N'Tiếp nhận sự cố',0,@err,@msg);

-- Bài 183 | Quản lý hồ sơ khách
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A03_STAFF ADD MEMBER [Test09_A03_STAFF];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A03_STAFF';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,3);
    
    EXECUTE AS USER = 'Test09_A03_STAFF';
    EXEC sys.sp_executesql N'EXEC qlnt.SaveTenant 1,''999999999999'',N''Khách thử'',''0000000000'';';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(183,N'Quản lý hồ sơ khách',0,@err,@msg);

-- Bài 184 | Không sửa hồ sơ cơ sở khác
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A03_STAFF ADD MEMBER [Test09_A03_STAFF];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A03_STAFF';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,3);
    
    EXECUTE AS USER = 'Test09_A03_STAFF';
    EXEC sys.sp_executesql N'EXEC qlnt.SaveTenant 1,''000000000002'',N''Khách thử'',''0000000000'';';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(184,N'Không sửa hồ sơ cơ sở khác',50908,@err,@msg);

-- Bài 185 | Không chốt hóa đơn
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A03_STAFF ADD MEMBER [Test09_A03_STAFF];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A03_STAFF';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,3);
    
    EXECUTE AS USER = 'Test09_A03_STAFF';
    EXEC sys.sp_executesql N'EXEC qlnt.sp_GenerateMonthlyInvoice 1,''20261201'',''20261231'';';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(185,N'Không chốt hóa đơn',229,@err,@msg);

-- Bài 186 | Không xem báo cáo toàn cơ sở
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A03_STAFF ADD MEMBER [Test09_A03_STAFF];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A03_STAFF';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,3);
    
    EXECUTE AS USER = 'Test09_A03_STAFF';
    EXEC sys.sp_executesql N'DECLARE @n int; SELECT @n=COUNT(*) FROM qlnt.MonthlyBranchRevenue ;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(186,N'Không xem báo cáo toàn cơ sở',229,@err,@msg);

-- Bài 187 | Thu tiền qua thủ tục
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A03_STAFF ADD MEMBER [Test09_A03_STAFF];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A03_STAFF';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,3);
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48; EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231';
    EXECUTE AS USER = 'Test09_A03_STAFF';
    EXEC sys.sp_executesql N'DECLARE @id bigint=(SELECT id FROM qlnt.Invoices WHERE contract_id=1 AND billing_month=12); EXEC qlnt.sp_RecordPayment @id,100000,''CASH''; IF NOT (EXISTS(SELECT 1 FROM qlnt.Invoices WHERE id=@id AND paid_amount=100000)) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(187,N'Thu tiền qua thủ tục',0,@err,@msg);

-- Bài 188 | Chặn đọc mật khẩu trực tiếp
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A03_STAFF ADD MEMBER [Test09_A03_STAFF];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A03_STAFF';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,3);
    
    EXECUTE AS USER = 'Test09_A03_STAFF';
    EXEC sys.sp_executesql N'DECLARE @n int; SELECT @n=COUNT(*) FROM dbo.staff_users ;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(188,N'Chặn đọc mật khẩu trực tiếp',229,@err,@msg);

-- Bài 189 | Chặn tự sửa ánh xạ người dùng
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A03_STAFF ADD MEMBER [Test09_A03_STAFF];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A03_STAFF';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,3);
    
    EXECUTE AS USER = 'Test09_A03_STAFF';
    EXEC sys.sp_executesql N'UPDATE qlnt.ActorMap SET staff_id=1 WHERE 1=0;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(189,N'Chặn tự sửa ánh xạ người dùng',229,@err,@msg);

-- Bài 190 | Chặn tự ghi nhật ký
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A03_STAFF ADD MEMBER [Test09_A03_STAFF];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A03_STAFF';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,3);
    
    EXECUTE AS USER = 'Test09_A03_STAFF';
    EXEC sys.sp_executesql N'EXEC dbo.sp_WriteAuditLog ''TEST'',''contracts'',1,1,1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(190,N'Chặn tự ghi nhật ký',229,@err,@msg);

-- Bài 191 | Chặn sửa hóa đơn trực tiếp
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A03_STAFF ADD MEMBER [Test09_A03_STAFF];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A03_STAFF';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,3);
    
    EXECUTE AS USER = 'Test09_A03_STAFF';
    EXEC sys.sp_executesql N'UPDATE dbo.invoices SET total_amount=1 WHERE 1=0;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(191,N'Chặn sửa hóa đơn trực tiếp',229,@err,@msg);

DROP USER [Test09_A03_STAFF];
SELECT bai AS Bai,N'A03_STAFF' AS VaiTro,ten AS BaiThu,mong_doi AS MaMongDoi,thuc_te AS MaThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua,ghi_chu AS ThongBao
FROM @tests ORDER BY bai;
GO
