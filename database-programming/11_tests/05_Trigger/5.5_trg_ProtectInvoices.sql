-- Bước 5.5 | Bảo vệ hóa đơn | dbo.trg_ProtectInvoices
-- Bài 23–26 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
USE QuanLyChuoiNhaTro;
IF DB_NAME() <> N'QuanLyChuoiNhaTro' OR @@TRANCOUNT <> 0 OR (@@OPTIONS & 2)<>0
    THROW 51900,N'Kiểm tra tên CSDL và mở tab mới với giao dịch tự động.',1;
SET NOCOUNT ON;
DECLARE @id bigint,@total decimal(18,0),@meter bigint,
    @pt varchar(29)='TEST'+LEFT(REPLACE(CONVERT(varchar(36),NEWID()),'-',''),24),
    @err int,@msg nvarchar(4000);
DECLARE @results TABLE(stt int, buoc varchar(8), doi_tuong sysname, test nvarchar(100), expected int, actual int, note nvarchar(4000));
SELECT TOP(1) @id=i.id,@total=i.total_amount,@meter=m.id
FROM dbo.invoices i JOIN dbo.meter_readings m ON i.contract_id=m.contract_id
 AND i.billing_year=m.billing_year AND i.billing_month=m.billing_month
WHERE i.status='UNPAID' AND i.paid_amount=0 AND i.total_amount>1000000
 AND NOT EXISTS(SELECT 1 FROM dbo.maintenance_tickets WHERE charged_invoice_id=i.id)
ORDER BY i.id;
IF @id IS NULL THROW 51900,N'Không có hóa đơn DEMO phù hợp.',1;
-- Bài 26 chấp nhận mã 547 do khóa ngoại hoặc 50007 do Trigger.
-- Bài 23 | Sửa tổng tiền
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.invoices SET total_amount=total_amount+500000 WHERE id=@id;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES (23,'5.5',N'trg_ProtectInvoices',N'Sửa tổng tiền',50008,@err,@msg);

-- Bài 24 | Hủy hóa đơn đã thu
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.invoices SET status='CANCELLED' WHERE id=(SELECT MIN(id) FROM dbo.invoices WHERE status='PAID');
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES (24,'5.5',N'trg_ProtectInvoices',N'Hủy hóa đơn đã thu',50011,@err,@msg);

-- Bài 25 | Hủy hóa đơn chưa thu
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.invoices SET status='CANCELLED' WHERE id=@id;
    IF NOT EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@id AND status='CANCELLED') THROW 51903,N'Không hủy được',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES (25,'5.5',N'trg_ProtectInvoices',N'Hủy hóa đơn chưa thu',0,@err,@msg);

-- Bài 26 | Xóa hóa đơn có chi tiết
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE dbo.invoices WHERE id=@id;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES (26,'5.5',N'trg_ProtectInvoices',N'Xóa hóa đơn có chi tiết',547,@err,@msg);


SELECT stt AS Bai, buoc AS Buoc, N'Trigger' AS Loai, doi_tuong AS DoiTuong, test AS BaiThu, expected AS MaMongDoi, actual AS MaThucTe,
 CASE WHEN expected=actual OR (stt=26 AND actual=50007) THEN 'PASS' ELSE 'FAIL' END AS KetQua,
 note AS ThongBao
FROM @results ORDER BY stt;
GO
