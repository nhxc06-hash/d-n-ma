-- Bài 215 | T10 | Khách chỉ xem hóa đơn của mình, không chốt hoặc thu tiền
-- Chạy bằng Run-Step10.ps1 -Case T10 trên bản sao mới. Không F5 trên CSDL đang học.
IF DB_NAME() NOT LIKE 'ChienT10[_]%' OR SESSION_CONTEXT(N'Test10') IS NULL
    THROW 52000,N'Hãy dùng Run-Step10.ps1 để tạo môi trường thử.',1;
CREATE USER [Test10] WITHOUT LOGIN;
ALTER ROLE QLNT_A04_TENANT ADD MEMBER [Test10];
INSERT qlnt.ActorMap(user_sid,tenant_id) SELECT sid,1 FROM sys.database_principals WHERE name='Test10';
EXECUTE AS USER='Test10';
IF (SELECT COUNT(*) FROM qlnt.Invoices)<>5 OR EXISTS(SELECT 1 FROM qlnt.Invoices WHERE contract_id<>1)
 THROW 52010,N'Lộ hóa đơn khách khác hoặc không thấy dữ liệu cá nhân.',1;
BEGIN TRY
    EXEC sys.sp_executesql N'EXEC qlnt.sp_GenerateMonthlyInvoice 1,''20261201'',''20261231'';';
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>229 THROW;
END CATCH;
BEGIN TRY
    EXEC sys.sp_executesql N'EXEC qlnt.sp_RecordPayment 1,10000,''CASH'';';
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>229 THROW;
END CATCH;
BEGIN TRY
    EXEC sys.sp_executesql N'SELECT id FROM dbo.invoices WHERE contract_id=2';
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>229 THROW;
END CATCH;
REVERT;

