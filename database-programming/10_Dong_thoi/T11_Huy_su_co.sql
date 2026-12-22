-- Bài 216 | T11 | Hủy khi chờ, từ chối sau khi tiếp nhận
-- Chạy bằng Run-Step10.ps1 -Case T11 trên bản sao mới. Không F5 trên CSDL đang học.
IF DB_NAME() NOT LIKE 'ChienT10[_]%' OR SESSION_CONTEXT(N'Test10') IS NULL
    THROW 52000,N'Hãy dùng Run-Step10.ps1 để tạo môi trường thử.',1;
DECLARE @x bigint,@y bigint;
EXEC dbo.sp_CreateTenantTicket 1,1,N'Điện',N'Đèn hỏng',NULL,@x OUTPUT;
EXEC dbo.sp_CancelTenantTicket @x,1;
EXEC dbo.sp_CreateTenantTicket 1,1,N'Nước',N'Vòi rò',NULL,@y OUTPUT;
EXEC dbo.sp_ProcessTicket 3,'ACCEPT',@y OUTPUT;
BEGIN TRY
    EXEC dbo.sp_CancelTenantTicket @y,1;
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50142 THROW;
END CATCH;
IF NOT EXISTS(SELECT 1 FROM dbo.maintenance_tickets WHERE id=@x AND status='CANCELLED')
 OR NOT EXISTS(SELECT 1 FROM dbo.maintenance_tickets WHERE id=@y AND status='IN_PROGRESS' AND handled_by=3)
 OR (SELECT COUNT(*) FROM dbo.audit_logs WHERE entity_name='maintenance_tickets' AND entity_id IN (@x,@y))<>4
 THROW 52011,N'Sai trạng thái phiếu hoặc số lần ghi nhật ký.',1;

