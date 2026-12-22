-- Bước 5.6.2 | Bảo vệ chi tiết hóa đơn | dbo.trg_ProtectInvoiceLines
-- Bài 28–29 • DEMO • Chạy toàn bộ file bằng F5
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
-- Bài 28 | Sửa dòng hóa đơn
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.invoice_lines SET unit_price=100000 WHERE invoice_id=@id AND line_no=1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES (28,'5.6.2',N'trg_ProtectInvoiceLines',N'Sửa dòng hóa đơn',50016,@err,@msg);

-- Bài 29 | Xóa dòng hóa đơn
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE dbo.invoice_lines WHERE invoice_id=@id;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES (29,'5.6.2',N'trg_ProtectInvoiceLines',N'Xóa dòng hóa đơn',50017,@err,@msg);


SELECT stt AS Bai, buoc AS Buoc, N'Trigger' AS Loai, doi_tuong AS DoiTuong, test AS BaiThu, expected AS MaMongDoi, actual AS MaThucTe,
 CASE WHEN expected=actual OR (stt=26 AND actual=50007) THEN 'PASS' ELSE 'FAIL' END AS KetQua,
 note AS ThongBao
FROM @results ORDER BY stt;
GO
