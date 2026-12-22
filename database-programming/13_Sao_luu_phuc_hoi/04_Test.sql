DBCC CHECKDB WITH NO_INFOMSGS,ALL_ERRORMSGS;
DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS;
IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo'))<>18
 OR OBJECT_ID('qlnt.ActorMap') IS NULL
 OR (SELECT COUNT(*) FROM sys.database_principals WHERE type='R' AND name LIKE 'QLNT[_]A0[1-4][_]%')<>4
 OR (SELECT COUNT(*) FROM sys.indexes WHERE name IN ('IX_Contracts_Room_Status','IX_Invoices_BillingPeriod','IX_Payments_PaidAt','IX_MeterReadings_Period') AND is_disabled=0)<>4
 OR EXISTS(SELECT 1 FROM sys.foreign_keys WHERE is_disabled=1 OR is_not_trusted=1)
 OR EXISTS(SELECT 1 FROM sys.check_constraints WHERE is_disabled=1 OR is_not_trusted=1)
 THROW 51301,N'Kiểm tra bảng, quyền, chỉ mục và ràng buộc',1;
