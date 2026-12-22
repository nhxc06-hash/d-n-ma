-- Bước 9.1 | QLNT_A01_ADMIN | Bài 154–164
-- F5 trong tab riêng với quyền DBA trên DEMO. Không cần tạo tài khoản trước.
-- Mỗi ca dùng user WITHOUT LOGIN trong giao dịch. ROLLBACK có thể làm nhảy số ID.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT OFF;
IF DB_NAME()<>N'QuanLyChuoiNhaTro' OR @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0
    THROW 50991,N'Mở tab riêng và chọn đúng CSDL.',1;
IF USER_ID('Test09_A01_ADMIN') IS NOT NULL OR DATABASE_PRINCIPAL_ID('QLNT_A01_ADMIN') IS NULL
    THROW 50992,N'Kiểm tra tên user thử và cài file 09 trước.',1;
CREATE USER [Test09_A01_ADMIN] WITHOUT LOGIN;
DECLARE @tests TABLE(bai int,ten nvarchar(160),mong_doi int,thuc_te int,ghi_chu nvarchar(4000));
DECLARE @err int,@msg nvarchar(4000),@sid varbinary(85),@original int=USER_ID();

-- Bài 154 | Xem đủ 3 cơ sở và 30 phòng
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A01_ADMIN ADD MEMBER [Test09_A01_ADMIN];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A01_ADMIN';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A01_ADMIN';
    EXEC sys.sp_executesql N'IF NOT ((SELECT COUNT(*) FROM qlnt.Branches)=3) THROW 50990,N''Sai kết quả phân quyền.'',1; IF NOT ((SELECT COUNT(*) FROM qlnt.Rooms)=30) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(154,N'Xem đủ 3 cơ sở và 30 phòng',0,@err,@msg);

-- Bài 155 | Đối soát tiền cọc toàn chuỗi
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A01_ADMIN ADD MEMBER [Test09_A01_ADMIN];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A01_ADMIN';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A01_ADMIN';
    EXEC sys.sp_executesql N'IF NOT ((SELECT SUM(total_deposit_held) FROM qlnt.DepositSummary)=84000000) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(155,N'Đối soát tiền cọc toàn chuỗi',0,@err,@msg);

-- Bài 156 | Xem doanh thu mọi cơ sở
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A01_ADMIN ADD MEMBER [Test09_A01_ADMIN];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A01_ADMIN';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A01_ADMIN';
    EXEC sys.sp_executesql N'IF NOT ((SELECT COUNT(DISTINCT branch_id) FROM qlnt.MonthlyBranchRevenue)=3) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(156,N'Xem doanh thu mọi cơ sở',0,@err,@msg);

-- Bài 157 | Quản lý danh mục dịch vụ
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A01_ADMIN ADD MEMBER [Test09_A01_ADMIN];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A01_ADMIN';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A01_ADMIN';
    EXEC sys.sp_executesql N'EXEC qlnt.SaveService ''TEST09'',N''Giặt đồ'',N''Lần'',15000,''PER_ROOM''; IF NOT (EXISTS(SELECT 1 FROM qlnt.Services WHERE code=''TEST09'')) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(157,N'Quản lý danh mục dịch vụ',0,@err,@msg);

-- Bài 158 | Tạo cơ sở và phân công nhân viên
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A01_ADMIN ADD MEMBER [Test09_A01_ADMIN];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A01_ADMIN';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A01_ADMIN';
    EXEC sys.sp_executesql N'EXEC qlnt.SaveBranch ''TEST09'',N''Cơ sở thử'',N''Hà Nội'',''0000000000''; EXEC qlnt.AssignBranch 3,2,1; IF NOT (EXISTS(SELECT 1 FROM qlnt.Assignments WHERE staff_id=3 AND branch_id=2)) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(158,N'Tạo cơ sở và phân công nhân viên',0,@err,@msg);

-- Bài 159 | Tạo nhân viên và kiểm tra nhật ký
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A01_ADMIN ADD MEMBER [Test09_A01_ADMIN];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A01_ADMIN';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A01_ADMIN';
    EXEC sys.sp_executesql N'DECLARE @hash varchar(64)=CONVERT(varchar(64),CRYPT_GEN_RANDOM(32),2); EXEC qlnt.SaveStaff ''test09'',N''Nhân viên thử'',''STAFF'',0,@password_hash=@hash; IF NOT (EXISTS(SELECT 1 FROM qlnt.Staff s JOIN qlnt.Audit a ON a.entity_id=s.id WHERE s.username=''test09'' AND a.staff_id=1 AND a.[action]=''SaveStaff'')) THROW 50990,N''Sai kết quả phân quyền.'',1;';
    REVERT;
    ROLLBACK;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF USER_ID()<>@original REVERT;
    IF XACT_STATE()<>0 ROLLBACK;
END CATCH;
IF USER_ID()<>@original THROW 50993,N'Kiểm tra phiên thử.',1;
INSERT @tests VALUES(159,N'Tạo nhân viên và kiểm tra nhật ký',0,@err,@msg);

-- Bài 160 | Không tự thu tiền thay A03
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A01_ADMIN ADD MEMBER [Test09_A01_ADMIN];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A01_ADMIN';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A01_ADMIN';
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
INSERT @tests VALUES(160,N'Không tự thu tiền thay A03',229,@err,@msg);

-- Bài 161 | Chặn đọc mật khẩu trực tiếp
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A01_ADMIN ADD MEMBER [Test09_A01_ADMIN];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A01_ADMIN';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A01_ADMIN';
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
INSERT @tests VALUES(161,N'Chặn đọc mật khẩu trực tiếp',229,@err,@msg);

-- Bài 162 | Chặn tự sửa ánh xạ người dùng
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A01_ADMIN ADD MEMBER [Test09_A01_ADMIN];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A01_ADMIN';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A01_ADMIN';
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
INSERT @tests VALUES(162,N'Chặn tự sửa ánh xạ người dùng',229,@err,@msg);

-- Bài 163 | Chặn tự ghi nhật ký
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A01_ADMIN ADD MEMBER [Test09_A01_ADMIN];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A01_ADMIN';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A01_ADMIN';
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
INSERT @tests VALUES(163,N'Chặn tự ghi nhật ký',229,@err,@msg);

-- Bài 164 | Chặn sửa hóa đơn trực tiếp
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    ALTER ROLE QLNT_A01_ADMIN ADD MEMBER [Test09_A01_ADMIN];
    SELECT @sid=sid FROM sys.database_principals WHERE name='Test09_A01_ADMIN';
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    INSERT qlnt.ActorMap(user_sid,staff_id) VALUES(@sid,1);
    
    EXECUTE AS USER = 'Test09_A01_ADMIN';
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
INSERT @tests VALUES(164,N'Chặn sửa hóa đơn trực tiếp',229,@err,@msg);

DROP USER [Test09_A01_ADMIN];
SELECT bai AS Bai,N'A01_ADMIN' AS VaiTro,ten AS BaiThu,mong_doi AS MaMongDoi,thuc_te AS MaThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua,ghi_chu AS ThongBao
FROM @tests ORDER BY bai;
GO
