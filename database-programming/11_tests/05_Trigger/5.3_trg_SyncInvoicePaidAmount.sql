-- Bước 5.3 | Đồng bộ thanh toán | dbo.trg_SyncInvoicePaidAmount
-- Bài 19–20 • DEMO • Chạy toàn bộ file bằng F5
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
-- Bài 19 | Thu hai đợt
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.payments(receipt_no,invoice_id,amount,payment_method,received_by) VALUES (@pt,@id,1000000,'CASH',1);
    IF NOT EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@id AND paid_amount=1000000 AND status='PARTIALLY_PAID')
        THROW 51901,N'Sai trạng thái hoặc tiền đợt 1',1;
    INSERT dbo.payments(receipt_no,invoice_id,amount,payment_method,received_by) VALUES (@pt+'B',@id,@total-1000000,'TRANSFER',1);
    IF NOT EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@id AND paid_amount=total_amount AND status='PAID')
        THROW 51902,N'Sai trạng thái hoặc tiền đợt 2',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES (19,'5.3',N'trg_SyncInvoicePaidAmount',N'Thu hai đợt',0,@err,@msg);

-- Bài 20 | Thu vượt dư nợ
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.payments(receipt_no,invoice_id,amount,payment_method,received_by) VALUES (@pt,@id,@total+500000,'CASH',1);
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES (20,'5.3',N'trg_SyncInvoicePaidAmount',N'Thu vượt dư nợ',50004,@err,@msg);


SELECT stt AS Bai, buoc AS Buoc, N'Trigger' AS Loai, doi_tuong AS DoiTuong, test AS BaiThu, expected AS MaMongDoi, actual AS MaThucTe,
 CASE WHEN expected=actual OR (stt=26 AND actual=50007) THEN 'PASS' ELSE 'FAIL' END AS KetQua,
 note AS ThongBao
FROM @results ORDER BY stt;
GO
