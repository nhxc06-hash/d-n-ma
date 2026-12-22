-- Bài 213 | T08 | Chặn thanh lý khi còn một hóa đơn trả thiếu
-- Chạy bằng Run-Step10.ps1 -Case T08 trên bản sao mới. Không F5 trên CSDL đang học.
IF DB_NAME() NOT LIKE 'ChienT10[_]%' OR SESSION_CONTEXT(N'Test10') IS NULL
    THROW 52000,N'Hãy dùng Run-Step10.ps1 để tạo môi trường thử.',1;
INSERT dbo.staff_branches(staff_id,branch_id) VALUES(2,2);
IF (SELECT COUNT(*) FROM dbo.invoices WHERE contract_id=2 AND status='PARTIALLY_PAID')<>1
 THROW 52008,N'Sai dữ liệu đầu vào.',1;
BEGIN TRY
    EXEC dbo.sp_TerminateContract 2,2,'20261130';
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50103 THROW;
END CATCH;
IF NOT EXISTS(SELECT 1 FROM dbo.contracts WHERE id=2 AND status='ACTIVE' AND refund_amount IS NULL AND terminated_at IS NULL)
 OR NOT EXISTS(SELECT 1 FROM dbo.rooms WHERE id=2 AND status='OCCUPIED')
 THROW 52008,N'Đã trả phòng hoặc hoàn cọc sai.',1;

