-- Bước 4.2 | Tỷ lệ lấp đầy | dbo.fn_GetRoomOccupancyRate
-- Bài 4 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
USE QuanLyChuoiNhaTro;
SET NOCOUNT ON;
DECLARE @checks TABLE(stt int, buoc varchar(8), doi_tuong sysname, test nvarchar(120), expected decimal(38,2), actual decimal(38,2));
-- Bài 4 | Số cơ sở có tỷ lệ lấp đầy 80%
INSERT @checks VALUES (4,'4.2',N'fn_GetRoomOccupancyRate',N'Số cơ sở có tỷ lệ lấp đầy 80%',
    3,
    (SELECT COUNT(*) FROM dbo.branches WHERE dbo.fn_GetRoomOccupancyRate(id)=80));

SELECT stt AS Bai, buoc AS Buoc, N'Function' AS Loai, doi_tuong AS DoiTuong, test AS BaiThu, expected AS MongDoi, actual AS ThucTe,
    CASE WHEN actual=expected OR (expected IS NULL AND actual IS NULL)
         THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @checks ORDER BY stt;
GO
