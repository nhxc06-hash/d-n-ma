-- Run.ps1 cung cấp đường dẫn mới cho mỗi lần chạy.
BACKUP DATABASE [__SOURCE__] TO DISK=N'__FILE__' WITH COPY_ONLY,CHECKSUM,STOP_ON_ERROR;
