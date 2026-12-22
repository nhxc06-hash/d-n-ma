-- Bước 3.2 | Doanh thu | dbo.v_MonthlyBranchRevenue
-- Bài 7–8 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
USE QuanLyChuoiNhaTro;
SET NOCOUNT ON;
DECLARE @checks TABLE(stt int, buoc varchar(8), doi_tuong sysname, test nvarchar(120), expected decimal(38,2), actual decimal(38,2));
-- Bài 7 | Phát sinh tháng 11/2026
INSERT @checks VALUES (7,'3.2',N'v_MonthlyBranchRevenue',N'Phát sinh tháng 11/2026',
    108967800,
    (SELECT SUM(total_billed) FROM dbo.v_MonthlyBranchRevenue WHERE revenue_year=2026 AND revenue_month=11));

-- Bài 8 | Thực thu tháng 11/2026
INSERT @checks VALUES (8,'3.2',N'v_MonthlyBranchRevenue',N'Thực thu tháng 11/2026',
    48000000,
    (SELECT SUM(total_collected) FROM dbo.v_MonthlyBranchRevenue WHERE revenue_year=2026 AND revenue_month=11));


SELECT stt AS Bai, buoc AS Buoc, N'View' AS Loai, doi_tuong AS DoiTuong, test AS BaiThu, expected AS MongDoi, actual AS ThucTe,
    CASE WHEN actual=expected OR (expected IS NULL AND actual IS NULL)
         THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @checks ORDER BY stt;
GO
