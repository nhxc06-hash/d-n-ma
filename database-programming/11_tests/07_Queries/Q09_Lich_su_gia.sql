-- Bước 7 | Q09 | Biến động giá phòng, điện và nước của một cơ sở
-- Chạy độc lập trên DEMO gốc. Chỉ tạo bảng tạm trong phiên hiện tại.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @branch_id bigint=1;
-- So sánh từng loại phòng riêng, không trộn giá điện với nước.
DECLARE @kq TABLE (bai int, noi_dung nvarchar(180), mong_doi decimal(38,2), thuc_te decimal(38,2));

DROP TABLE IF EXISTS #TestQ09;
;WITH gia AS (
    SELECT branch_id,'RENT' AS loai,room_type_id,valid_from,valid_to,monthly_price AS don_gia
    FROM dbo.room_rates WHERE branch_id=@branch_id
    UNION ALL
    SELECT branch_id,utility_type,NULL,valid_from,valid_to,unit_price
    FROM dbo.utility_rates WHERE branch_id=@branch_id
), lich_su AS (
    SELECT *,LAG(don_gia) OVER(PARTITION BY branch_id,loai,room_type_id ORDER BY valid_from) AS gia_truoc,
           LEAD(valid_from) OVER(PARTITION BY branch_id,loai,room_type_id ORDER BY valid_from) AS lan_doi_tiep
    FROM gia
), ket_qua AS (
SELECT g.*,rt.name AS loai_phong,g.don_gia-g.gia_truoc AS chenh_lech
FROM lich_su g LEFT JOIN dbo.room_types rt ON rt.id=g.room_type_id
)
SELECT * INTO #TestQ09 FROM ket_qua;

-- Bài 124 | Đủ lịch sử ba nhóm giá
INSERT @kq SELECT 124,N'Đủ lịch sử ba nhóm giá',6,COUNT(*)
FROM #TestQ09;

-- Bài 125 | Giá phòng tăng
INSERT @kq SELECT 125,N'Giá phòng tăng',200000,MAX(chenh_lech)
FROM #TestQ09 WHERE loai='RENT' AND chenh_lech IS NOT NULL;

-- Bài 126 | Giá điện tăng
INSERT @kq SELECT 126,N'Giá điện tăng',200,MAX(chenh_lech)
FROM #TestQ09 WHERE loai='ELECTRIC' AND chenh_lech IS NOT NULL;

-- Bài 127 | Giá nước tăng
INSERT @kq SELECT 127,N'Giá nước tăng',2000,MAX(chenh_lech)
FROM #TestQ09 WHERE loai='WATER' AND chenh_lech IS NOT NULL;

-- Bài 128 | Ba mức đầu không có giá trước
INSERT @kq SELECT 128,N'Ba mức đầu không có giá trước',3,COUNT(*)-SUM(CASE WHEN gia_truoc IS NOT NULL THEN 1 ELSE 0 END)
FROM #TestQ09;
DROP TABLE #TestQ09;
SELECT bai AS Bai,'7' AS Buoc,'Q09' AS TruyVan,noi_dung AS BaiThu,mong_doi AS MongDoi,thuc_te AS ThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @kq ORDER BY bai;
GO


