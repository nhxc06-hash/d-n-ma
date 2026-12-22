-- Bước 9.2 | QLNT_A02_MANAGER | Bài 165–178
-- F5 trong tab riêng với quyền DBA trên DEMO. Không cần tạo tài khoản trước.
-- Mỗi ca dùng user WITHOUT LOGIN trong giao dịch. ROLLBACK có thể làm nhảy số ID.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT OFF;
IF DB_NAME()<>N'QuanLyChuoiNhaTro' OR @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0
    THROW 50991,N'Mở tab riêng và chọn đúng CSDL.',1;
IF USER_ID('Test09_A02_MANAGER') IS NOT NULL OR DATABASE_PRINCIPAL_ID('QLNT_A02_MANAGER') IS NULL
    THROW 50992,N'Kiểm tra tên user thử và cài file 09 trước.',1;
CREATE USER [Test09_A02_MANAGER] WITHOUT LOGIN;
DECLARE @tests TABLE(bai int,ten nvarchar(160),mong_doi int,thuc_te int,ghi_chu nvarchar(4000));
DECLARE @err int,@msg nvarchar(4000),@sid varbinary(85),@original int=USER_ID();

-- Bài 165 | Chỉ thấy cơ sở 1
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
    EXEC sys.sp_executesql N'IF NOT ((SELECT COUNT(*) FROM qlnt.Rooms)=10) THROW 50990,N''Sai kết quả phân quyền.'',1; IF NOT (NOT EXISTS(SELECT 1 FROM qlnt.Rooms WHERE branch_id<>1)) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(165,N'Chỉ thấy cơ sở 1',0,@err,@msg);

-- Bài 166 | Không thấy hợp đồng cơ sở 2
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
    EXEC sys.sp_executesql N'IF NOT ((SELECT COUNT(*) FROM qlnt.Contracts)=8) THROW 50990,N''Sai kết quả phân quyền.'',1; IF NOT (NOT EXISTS(SELECT 1 FROM qlnt.Contracts WHERE id=2)) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(166,N'Không thấy hợp đồng cơ sở 2',0,@err,@msg);

-- Bài 167 | Báo cáo đúng phạm vi
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
    EXEC sys.sp_executesql N'IF NOT ((SELECT COUNT(*) FROM qlnt.DepositSummary)=1) THROW 50990,N''Sai kết quả phân quyền.'',1; IF NOT (NOT EXISTS(SELECT 1 FROM qlnt.MonthlyBranchRevenue WHERE branch_id<>1)) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(167,N'Báo cáo đúng phạm vi',0,@err,@msg);

-- Bài 168 | Đăng ký phòng tại cơ sở mình
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
    EXEC sys.sp_executesql N'EXEC qlnt.SaveRoom 1,''TEST09'',1,1; IF NOT ((SELECT COUNT(*) FROM qlnt.Rooms)=11) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(168,N'Đăng ký phòng tại cơ sở mình',0,@err,@msg);

-- Bài 169 | Chặn thêm phòng ngoài cơ sở
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
    EXEC sys.sp_executesql N'EXEC qlnt.SaveRoom 2,''TEST09'',1,1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(169,N'Chặn thêm phòng ngoài cơ sở',50902,@err,@msg);

-- Bài 170 | Chặn thanh lý hợp đồng cơ sở khác
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
    EXEC sys.sp_executesql N'EXEC qlnt.sp_TerminateContract 2,''20261130'';';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(170,N'Chặn thanh lý hợp đồng cơ sở khác',50100,@err,@msg);

-- Bài 171 | Ghi điện nước và chốt hóa đơn
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
    EXEC sys.sp_executesql N'EXEC qlnt.sp_RecordMeterReading 1,2026,12,720,48;EXEC qlnt.sp_GenerateMonthlyInvoice 1,''20261201'',''20261231''; IF NOT (EXISTS(SELECT 1 FROM qlnt.Invoices WHERE contract_id=1 AND billing_month=12 AND total_amount=4406000)) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(171,N'Ghi điện nước và chốt hóa đơn',0,@err,@msg);

-- Bài 172 | Thiết lập giá mới
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
    EXEC sys.sp_executesql N'EXEC qlnt.SetRoomRate 1,1,3800000,''20990101''; EXEC qlnt.SetUtilityRate 1,''WATER'',28000,''20990101''; IF NOT (EXISTS(SELECT 1 FROM qlnt.UtilityRates WHERE unit_price=28000)) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(172,N'Thiết lập giá mới',0,@err,@msg);

-- Bài 173 | Không cấp quyền nhân viên
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
    EXEC sys.sp_executesql N'EXEC qlnt.AssignBranch 3,2,1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(173,N'Không cấp quyền nhân viên',229,@err,@msg);

-- Bài 174 | Không gọi thủ tục gốc bằng mã quản lý khác
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
    EXEC sys.sp_executesql N'EXEC dbo.sp_TerminateContract 2,2,''20261130'';';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(174,N'Không gọi thủ tục gốc bằng mã quản lý khác',229,@err,@msg);

-- Bài 175 | Chặn đọc mật khẩu trực tiếp
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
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
INSERT @tests VALUES(175,N'Chặn đọc mật khẩu trực tiếp',229,@err,@msg);

-- Bài 176 | Chặn tự sửa ánh xạ người dùng
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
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
INSERT @tests VALUES(176,N'Chặn tự sửa ánh xạ người dùng',229,@err,@msg);

-- Bài 177 | Chặn tự ghi nhật ký
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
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
INSERT @tests VALUES(177,N'Chặn tự ghi nhật ký',229,@err,@msg);

-- Bài 178 | Chặn sửa hóa đơn trực tiếp
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test09_A02_MANAGER];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A02_MANAGER';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,2);
    
    EXECUTE AS USER = 'Test09_A02_MANAGER';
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
INSERT @tests VALUES(178,N'Chặn sửa hóa đơn trực tiếp',229,@err,@msg);

DROP USER [Test09_A02_MANAGER];
SELECT bai AS Bai,N'A02_MANAGER' AS VaiTro,ten AS BaiThu,mong_doi AS MaMongDoi,thuc_te AS MaThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua,ghi_chu AS ThongBao
FROM @tests ORDER BY bai;
GO
