-- Bước 3.1 | Tình trạng phòng | dbo.v_RoomCurrentStatus
-- Bài 5–6 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
USE QuanLyChuoiNhaTro;
SET NOCOUNT ON;
DECLARE @checks TABLE(stt int, buoc varchar(8), doi_tuong sysname, test nvarchar(120), expected decimal(38,2), actual decimal(38,2));
-- Bài 5 | Tổng số phòng
INSERT @checks VALUES (5,'3.1',N'v_RoomCurrentStatus',N'Tổng số phòng',
    30,
    (SELECT COUNT(*) FROM dbo.v_RoomCurrentStatus));

-- Bài 6 | Phòng đang thuê
INSERT @checks VALUES (6,'3.1',N'v_RoomCurrentStatus',N'Phòng đang thuê',
    24,
    (SELECT COUNT(*) FROM dbo.v_RoomCurrentStatus WHERE room_status='OCCUPIED'));


SELECT stt AS Bai, buoc AS Buoc, N'View' AS Loai, doi_tuong AS DoiTuong, test AS BaiThu, expected AS MongDoi, actual AS ThucTe,
    CASE WHEN actual=expected OR (expected IS NULL AND actual IS NULL)
         THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @checks ORDER BY stt;
GO
