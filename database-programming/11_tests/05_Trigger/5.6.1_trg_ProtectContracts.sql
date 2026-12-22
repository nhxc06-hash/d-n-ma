-- Bước 5.6.1 | Bảo vệ hợp đồng | dbo.trg_ProtectContracts
-- Bài 27 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
USE QuanLyChuoiNhaTro;
IF DB_NAME() <> N'QuanLyChuoiNhaTro' OR @@TRANCOUNT <> 0 OR (@@OPTIONS & 2)<>0
    THROW 51900,N'Kiểm tra tên CSDL và mở tab mới với giao dịch tự động.',1;
SET NOCOUNT ON;
DECLARE @id bigint,@total decimal(18,0),@meter bigint,
    @pt varchar(29)='TEST'+LEFT(REPLACE(CONVERT(varchar(36),NEWID()),'-',''),24),
    @err int,@msg nvarchar(4000);
DECLARE @results TABLE(stt int, buoc varchar(8), doi_tuong sysname, test nvarchar(100), expected int, actual int, note nvarchar(4000));
-- Bài 27 | Xóa hợp đồng
SELECT @err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE dbo.contracts WHERE id=(SELECT MIN(id) FROM dbo.contracts);
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES (27,'5.6.1',N'trg_ProtectContracts',N'Xóa hợp đồng',50015,@err,@msg);


SELECT stt AS Bai, buoc AS Buoc, N'Trigger' AS Loai, doi_tuong AS DoiTuong, test AS BaiThu, expected AS MaMongDoi, actual AS MaThucTe,
 CASE WHEN expected=actual OR (stt=26 AND actual=50007) THEN 'PASS' ELSE 'FAIL' END AS KetQua,
 note AS ThongBao
FROM @results ORDER BY stt;
GO
