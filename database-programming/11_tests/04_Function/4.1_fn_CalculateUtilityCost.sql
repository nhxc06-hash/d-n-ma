-- Bước 4.1 | Tiền điện nước | dbo.fn_CalculateUtilityCost
-- Bài 1–3 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
USE QuanLyChuoiNhaTro;
SET NOCOUNT ON;
DECLARE @checks TABLE(stt int, buoc varchar(8), doi_tuong sysname, test nvarchar(120), expected decimal(38,2), actual decimal(38,2));
-- Bài 1 | Tiền điện
INSERT @checks VALUES (1,'4.1',N'fn_CalculateUtilityCost',N'Tiền điện',
    456000,
    dbo.fn_CalculateUtilityCost(1,'ELECTRIC',120,'20261130'));

-- Bài 2 | Tiền nước
INSERT @checks VALUES (2,'4.1',N'fn_CalculateUtilityCost',N'Tiền nước',
    200000,
    dbo.fn_CalculateUtilityCost(1,'WATER',8,'20261130'));

-- Bài 3 | Lượng âm trả NULL
INSERT @checks VALUES (3,'4.1',N'fn_CalculateUtilityCost',N'Lượng âm trả NULL',
    NULL,
    dbo.fn_CalculateUtilityCost(1,'WATER',-1,'20261130'));


SELECT stt AS Bai, buoc AS Buoc, N'Function' AS Loai, doi_tuong AS DoiTuong, test AS BaiThu, expected AS MongDoi, actual AS ThucTe,
    CASE WHEN actual=expected OR (expected IS NULL AND actual IS NULL)
         THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @checks ORDER BY stt;
GO
