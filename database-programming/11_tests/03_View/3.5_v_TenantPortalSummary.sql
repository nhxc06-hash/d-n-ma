-- Bước 3.5 | Cổng khách thuê | dbo.v_TenantPortalSummary
-- Bài 13–14 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
USE QuanLyChuoiNhaTro;
SET NOCOUNT ON;
DECLARE @checks TABLE(stt int, buoc varchar(8), doi_tuong sysname, test nvarchar(120), expected decimal(38,2), actual decimal(38,2));
-- Bài 13 | Số kỳ của khách 1
INSERT @checks VALUES (13,'3.5',N'v_TenantPortalSummary',N'Số kỳ của khách 1',
    5,
    (SELECT COUNT(*) FROM dbo.v_TenantPortalSummary WHERE tenant_id=1));

-- Bài 14 | Tiền hóa đơn khách 1 tháng 11/2026
INSERT @checks VALUES (14,'3.5',N'v_TenantPortalSummary',N'Tiền hóa đơn khách 1 tháng 11/2026',
    4406000,
    (SELECT SUM(total_amount) FROM dbo.v_TenantPortalSummary WHERE tenant_id=1 AND billing_year=2026 AND billing_month=11));

SELECT stt AS Bai, buoc AS Buoc, N'View' AS Loai, doi_tuong AS DoiTuong, test AS BaiThu, expected AS MongDoi, actual AS ThucTe,
    CASE WHEN actual=expected OR (expected IS NULL AND actual IS NULL)
         THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @checks ORDER BY stt;
GO
