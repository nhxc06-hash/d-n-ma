-- Bài 214 | T09 | Quản lý Cầu Giấy không thấy và không thể thanh lý hợp đồng Hà Đông
-- Chạy bằng Run-Step10.ps1 -Case T09 trên bản sao mới. Không F5 trên CSDL đang học.
IF DB_NAME() NOT LIKE 'ChienT10[_]%' OR SESSION_CONTEXT(N'Test10') IS NULL
    THROW 52000,N'Hãy dùng Run-Step10.ps1 để tạo môi trường thử.',1;
CREATE USER [Test10] WITHOUT LOGIN;
ALTER ROLE QLNT_A02_MANAGER ADD MEMBER [Test10];
INSERT qlnt.ActorMap(user_sid,staff_id) SELECT sid,2 FROM sys.database_principals WHERE name='Test10';
EXECUTE AS USER='Test10';
IF NOT EXISTS(SELECT 1 FROM qlnt.Contracts WHERE id=1) OR EXISTS(SELECT 1 FROM qlnt.Contracts WHERE id=2)
 THROW 52009,N'Sai phạm vi xem hợp đồng.',1;
BEGIN TRY
    EXEC qlnt.sp_TerminateContract 2,'20261130';
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50100 THROW;
END CATCH;
BEGIN TRY
    EXEC sys.sp_executesql N'UPDATE dbo.contracts SET deposit_amount=1 WHERE id=2';
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>229 THROW;
END CATCH;
REVERT;
IF NOT EXISTS(SELECT 1 FROM dbo.contracts WHERE id=2 AND status='ACTIVE' AND deposit_amount=3500000)
 THROW 52009,N'Hợp đồng đã bị sửa.',1;

