-- Bài 207 | T02 | Khách cơ sở 2 không được đứng tên thêm ở cơ sở 1
-- Chạy bằng Run-Step10.ps1 -Case T02 trên bản sao mới. Không F5 trên CSDL đang học.
IF DB_NAME() NOT LIKE 'ChienT10[_]%' OR SESSION_CONTEXT(N'Test10') IS NULL
    THROW 52000,N'Hãy dùng Run-Step10.ps1 để tạo môi trường thử.',1;
BEGIN TRY
    EXEC dbo.sp_CreateContract 'T02',25,2,2,'20261101','20271101',3500000,0,0,0;
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50030 THROW;
END CATCH;
IF EXISTS(SELECT 1 FROM dbo.contracts WHERE contract_no='T02')
 OR NOT EXISTS(SELECT 1 FROM dbo.rooms WHERE id=25 AND status='AVAILABLE')
 THROW 52002,N'Vẫn phát sinh hợp đồng hoặc phòng không còn trống.',1;

