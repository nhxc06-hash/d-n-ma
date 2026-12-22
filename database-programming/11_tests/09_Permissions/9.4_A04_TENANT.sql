-- Bước 9.4 | QLNT_A04_TENANT | Bài 192–205
-- F5 trong tab riêng với quyền DBA trên DEMO. Không cần tạo tài khoản trước.
-- Mỗi ca dùng user WITHOUT LOGIN trong giao dịch. ROLLBACK có thể làm nhảy số ID.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT OFF;
IF DB_NAME()<>N'QuanLyChuoiNhaTro' OR @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0
    THROW 50991,N'Mở tab riêng và chọn đúng CSDL.',1;
IF USER_ID('Test09_A04_TENANT') IS NOT NULL OR DATABASE_PRINCIPAL_ID('QLNT_A04_TENANT') IS NULL
    THROW 50992,N'Kiểm tra tên user thử và cài file 09 trước.',1;
CREATE USER [Test09_A04_TENANT] WITHOUT LOGIN;
DECLARE @tests TABLE(bai int,ten nvarchar(160),mong_doi int,thuc_te int,ghi_chu nvarchar(4000));
DECLARE @err int,@msg nvarchar(4000),@sid varbinary(85),@original int=USER_ID();

-- Bài 192 | Chỉ thấy hợp đồng và cổng cá nhân
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A04_TENANT';
    EXEC sys.sp_executesql N'IF NOT ((SELECT COUNT(*) FROM qlnt.Contracts)=1) THROW 50990,N''Sai kết quả phân quyền.'',1; IF NOT ((SELECT COUNT(*) FROM qlnt.MyPortal)=5) THROW 50990,N''Sai kết quả phân quyền.'',1; IF NOT (NOT EXISTS(SELECT 1 FROM qlnt.MyPortal WHERE tenant_id<>1)) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(192,N'Chỉ thấy hợp đồng và cổng cá nhân',0,@err,@msg);

-- Bài 193 | Chỉ thấy hóa đơn, điện nước, phiếu thu của mình
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A04_TENANT';
    EXEC sys.sp_executesql N'IF NOT ((SELECT COUNT(*) FROM qlnt.Invoices)=5) THROW 50990,N''Sai kết quả phân quyền.'',1; IF NOT ((SELECT COUNT(*) FROM qlnt.InvoiceLines)=20) THROW 50990,N''Sai kết quả phân quyền.'',1; IF NOT ((SELECT COUNT(*) FROM qlnt.MeterReadings)=5) THROW 50990,N''Sai kết quả phân quyền.'',1; IF NOT ((SELECT COUNT(*) FROM qlnt.Payments)=6) THROW 50990,N''Sai kết quả phân quyền.'',1; IF NOT (NOT EXISTS(SELECT 1 FROM qlnt.Invoices WHERE contract_id<>1)) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(193,N'Chỉ thấy hóa đơn, điện nước, phiếu thu của mình',0,@err,@msg);

-- Bài 194 | Gửi rồi hủy phiếu của mình
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A04_TENANT';
    EXEC sys.sp_executesql N'DECLARE @ticket bigint; EXEC qlnt.sp_CreateTenantTicket 1,N''Điện'',N''Hỏng đèn'',NULL,@ticket OUTPUT; EXEC qlnt.sp_CancelTenantTicket @ticket; IF NOT (EXISTS(SELECT 1 FROM qlnt.Tickets WHERE id=@ticket AND status=''CANCELLED'')) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(194,N'Gửi rồi hủy phiếu của mình',0,@err,@msg);

-- Bài 195 | Không báo sự cố phòng khác
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A04_TENANT';
    EXEC sys.sp_executesql N'EXEC qlnt.sp_CreateTenantTicket 2,N''Điện'',N''Hỏng đèn'';';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(195,N'Không báo sự cố phòng khác',50140,@err,@msg);

-- Bài 196 | Không hủy sự cố của người khác
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    UPDATE qlnt.ActorMap SET tenant_id=2 WHERE user_sid=@sid;
    EXECUTE AS USER = 'Test09_A04_TENANT';
    EXEC sys.sp_executesql N'EXEC qlnt.sp_CancelTenantTicket 1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(196,N'Không hủy sự cố của người khác',50140,@err,@msg);

-- Bài 197 | Không chốt hóa đơn
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A04_TENANT';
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
INSERT @tests VALUES(197,N'Không chốt hóa đơn',229,@err,@msg);

-- Bài 198 | Không thu tiền
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A04_TENANT';
    EXEC sys.sp_executesql N'EXEC qlnt.sp_RecordPayment 1,10000,''CASH'';';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(198,N'Không thu tiền',229,@err,@msg);

-- Bài 199 | Không đọc view gốc chưa lọc
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A04_TENANT';
    EXEC sys.sp_executesql N'DECLARE @n int; SELECT @n=COUNT(*) FROM dbo.v_TenantPortalSummary ;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(199,N'Không đọc view gốc chưa lọc',229,@err,@msg);

-- Bài 200 | Không đọc bảng hóa đơn gốc
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A04_TENANT';
    EXEC sys.sp_executesql N'DECLARE @n int; SELECT @n=COUNT(*) FROM dbo.invoices ;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(200,N'Không đọc bảng hóa đơn gốc',229,@err,@msg);

-- Bài 201 | Khóa cổng thì mất quyền đọc
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    UPDATE dbo.tenants SET is_portal_active=0 WHERE id=1;
    EXECUTE AS USER = 'Test09_A04_TENANT';
    EXEC sys.sp_executesql N'IF NOT ((SELECT COUNT(*) FROM qlnt.MyPortal)=0) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(201,N'Khóa cổng thì mất quyền đọc',0,@err,@msg);

-- Bài 202 | Chặn đọc mật khẩu trực tiếp
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A04_TENANT';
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
INSERT @tests VALUES(202,N'Chặn đọc mật khẩu trực tiếp',229,@err,@msg);

-- Bài 203 | Chặn tự sửa ánh xạ người dùng
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A04_TENANT';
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
INSERT @tests VALUES(203,N'Chặn tự sửa ánh xạ người dùng',229,@err,@msg);

-- Bài 204 | Chặn tự ghi nhật ký
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A04_TENANT';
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
INSERT @tests VALUES(204,N'Chặn tự ghi nhật ký',229,@err,@msg);

-- Bài 205 | Chặn sửa hóa đơn trực tiếp
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test09_A04_TENANT];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A04_TENANT';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,tenant_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A04_TENANT';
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
INSERT @tests VALUES(205,N'Chặn sửa hóa đơn trực tiếp',229,@err,@msg);

DROP USER [Test09_A04_TENANT];
SELECT bai AS Bai,N'A04_TENANT' AS VaiTro,ten AS BaiThu,mong_doi AS MaMongDoi,thuc_te AS MaThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua,ghi_chu AS ThongBao
FROM @tests ORDER BY bai;
GO
