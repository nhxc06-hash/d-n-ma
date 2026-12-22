-- Chỉ phục hồi dưới tên mới, không dùng REPLACE.
IF DB_ID(N'__TARGET__') IS NOT NULL THROW 51300,N'CSDL đích đã tồn tại',1;
RESTORE DATABASE [__TARGET__] FROM DISK=N'__FILE__'
WITH MOVE N'__SOURCE__' TO N'__DATA__', MOVE N'__SOURCE___log' TO N'__LOG__', CHECKSUM,RECOVERY;
