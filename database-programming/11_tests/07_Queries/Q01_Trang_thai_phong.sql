-- Bước 7 | Q01 | Tình trạng phòng và khách đại diện tại một cơ sở
-- Chạy độc lập trên DEMO gốc. Chỉ tạo bảng tạm trong phiên hiện tại.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @branch_id bigint=3;
DECLARE @kq TABLE (bai int, noi_dung nvarchar(180), mong_doi decimal(38,2), thuc_te decimal(38,2));

DROP TABLE IF EXISTS #TestQ01;
;WITH ket_qua AS (
SELECT r.room_code, r.floor_no, r.status,
       CASE r.status WHEN 'AVAILABLE' THEN N'Trống' WHEN 'OCCUPIED' THEN N'Đang thuê'
                     WHEN 'MAINTENANCE' THEN N'Bảo trì' END AS tinh_trang,
       t.full_name AS khach_dai_dien, c.contract_no
FROM dbo.rooms r
LEFT JOIN dbo.contracts c ON c.room_id=r.id AND c.status='ACTIVE'
LEFT JOIN dbo.tenants t ON t.id=c.tenant_id
WHERE r.branch_id=@branch_id
)
SELECT * INTO #TestQ01 FROM ket_qua;

-- Bài 88 | Số phòng tại cơ sở 3
INSERT @kq SELECT 88,N'Số phòng tại cơ sở 3',10,COUNT(*)
FROM #TestQ01;

-- Bài 89 | Phòng có khách đại diện
INSERT @kq SELECT 89,N'Phòng có khách đại diện',8,SUM(CASE WHEN khach_dai_dien IS NOT NULL THEN 1 ELSE 0 END)
FROM #TestQ01;

-- Bài 90 | Phòng trống
INSERT @kq SELECT 90,N'Phòng trống',1,SUM(CASE WHEN status='AVAILABLE' AND khach_dai_dien IS NULL THEN 1 ELSE 0 END)
FROM #TestQ01;

-- Bài 91 | Phòng bảo trì
INSERT @kq SELECT 91,N'Phòng bảo trì',1,SUM(CASE WHEN status='MAINTENANCE' THEN 1 ELSE 0 END)
FROM #TestQ01;
DROP TABLE #TestQ01;
SELECT bai AS Bai,'7' AS Buoc,'Q01' AS TruyVan,noi_dung AS BaiThu,mong_doi AS MongDoi,thuc_te AS ThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @kq ORDER BY bai;
GO


