-- Bài 217 | T12 | Sao lưu và phục hồi sang instance khác
-- Chạy bằng Run-Step10.ps1 -Case T12 trên bản sao mới. Không F5 trên CSDL đang học.
IF DB_NAME() NOT LIKE 'ChienT10[_]%' OR SESSION_CONTEXT(N'Test10') IS NULL
    THROW 52000,N'Hãy dùng Run-Step10.ps1 để tạo môi trường thử.',1;
-- @SNAPSHOT
DBCC CHECKDB WITH NO_INFOMSGS,ALL_ERRORMSGS;
DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS;
IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo'))<>18
 OR OBJECT_ID('qlnt.ActorMap') IS NULL OR (SELECT COUNT(*) FROM dbo.invoices)<>120
 OR (SELECT SUM(total_amount) FROM dbo.invoices)<>544839000
 OR (SELECT SUM(amount) FROM dbo.payments)<>495963400
 OR (SELECT SUM(deposit_amount) FROM dbo.contracts)<>84000000
 THROW 52012,N'Sai cấu trúc hoặc tổng tiền DEMO.',1;
-- @BACKUP
BACKUP DATABASE [__SOURCE__] TO DISK=N'__FILE__' WITH COPY_ONLY,CHECKSUM;
-- @RESTORE
RESTORE VERIFYONLY FROM DISK=N'__FILE__' WITH CHECKSUM;
RESTORE DATABASE [__TARGET__] FROM DISK=N'__FILE__'
WITH MOVE N'__SOURCE__' TO N'__DATA__', MOVE N'__SOURCE___log' TO N'__LOG__', CHECKSUM,RECOVERY;

