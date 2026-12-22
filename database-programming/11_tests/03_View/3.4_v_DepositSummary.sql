-- Bước 3.4 | Quỹ tiền cọc | dbo.v_DepositSummary
-- Bài 11–12 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
USE QuanLyChuoiNhaTro;
SET NOCOUNT ON;
DECLARE @checks TABLE(stt int, buoc varchar(8), doi_tuong sysname, test nvarchar(120), expected decimal(38,2), actual decimal(38,2));
-- Bài 11 | Tiền cọc đang giữ
INSERT @checks VALUES (11,'3.4',N'v_DepositSummary',N'Tiền cọc đang giữ',
    84000000,
    (SELECT SUM(total_deposit_held) FROM dbo.v_DepositSummary));

-- Bài 12 | Số cơ sở lệch quỹ cọc
INSERT @checks VALUES (12,'3.4',N'v_DepositSummary',N'Số cơ sở lệch quỹ cọc',
    0,
    (SELECT COUNT(*) FROM dbo.v_DepositSummary WHERE total_deposit_received<>total_deposit_held+total_deposit_deducted+total_deposit_refunded));


SELECT stt AS Bai, buoc AS Buoc, N'View' AS Loai, doi_tuong AS DoiTuong, test AS BaiThu, expected AS MongDoi, actual AS ThucTe,
    CASE WHEN actual=expected OR (expected IS NULL AND actual IS NULL)
         THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @checks ORDER BY stt;
GO
