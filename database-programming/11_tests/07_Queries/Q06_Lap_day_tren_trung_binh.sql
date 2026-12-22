-- Bước 7 | Q06 | Cơ sở có tỷ lệ lấp đầy cao hơn toàn chuỗi
-- Chạy độc lập trên DEMO gốc. Chỉ tạo bảng tạm trong phiên hiện tại.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
-- Tỷ lệ toàn chuỗi = tổng phòng đang thuê / tổng phòng, tính cả phòng bảo trì.
-- So sánh trước khi làm tròn. Bộ DEMO có 3 cơ sở cùng 80% nên trả 0 dòng.
DECLARE @kq TABLE (bai int, noi_dung nvarchar(180), mong_doi decimal(38,2), thuc_te decimal(38,2));

DROP TABLE IF EXISTS #TestQ06;
;WITH thong_ke AS (
    SELECT branch_id,COUNT_BIG(*) AS so_phong,
           SUM(CONVERT(bigint,CASE WHEN status='OCCUPIED' THEN 1 ELSE 0 END)) AS dang_thue
    FROM dbo.rooms GROUP BY branch_id
), chuoi AS (
    SELECT SUM(dang_thue) AS da_thue,SUM(so_phong) AS tong FROM thong_ke
), ket_qua AS (
SELECT b.id AS branch_id,b.name AS co_so,t.so_phong,t.dang_thue,
       CAST(100.0*t.dang_thue/t.so_phong AS decimal(5,2)) AS ty_le,
       CAST(100.0*c.da_thue/c.tong AS decimal(5,2)) AS ty_le_chuoi
FROM thong_ke t JOIN dbo.branches b ON b.id=t.branch_id CROSS JOIN chuoi c
WHERE CAST(t.dang_thue AS decimal(19,0))*c.tong>CAST(c.da_thue AS decimal(19,0))*t.so_phong
)
SELECT * INTO #TestQ06 FROM ket_qua;

-- Bài 109 | Cả ba cơ sở cùng 80%
INSERT @kq SELECT 109,N'Cả ba cơ sở cùng 80%',0,COUNT(*)
FROM #TestQ06;
DROP TABLE #TestQ06;

-- Giả lập phòng 25 có khách trong CTE.

DROP TABLE IF EXISTS #TestQ06B;
;WITH thong_ke AS (
    SELECT branch_id,COUNT_BIG(*) AS so_phong,
           SUM(CONVERT(bigint,CASE WHEN status='OCCUPIED' THEN 1 ELSE 0 END)) AS dang_thue
    FROM (SELECT branch_id,CASE WHEN id=25 THEN 'OCCUPIED' ELSE status END AS status FROM dbo.rooms) r GROUP BY branch_id
), chuoi AS (
    SELECT SUM(dang_thue) AS da_thue,SUM(so_phong) AS tong FROM thong_ke
), ket_qua AS (
SELECT b.id AS branch_id,b.name AS co_so,t.so_phong,t.dang_thue,
       CAST(100.0*t.dang_thue/t.so_phong AS decimal(5,2)) AS ty_le,
       CAST(100.0*c.da_thue/c.tong AS decimal(5,2)) AS ty_le_chuoi
FROM thong_ke t JOIN dbo.branches b ON b.id=t.branch_id CROSS JOIN chuoi c
WHERE CAST(t.dang_thue AS decimal(19,0))*c.tong>CAST(c.da_thue AS decimal(19,0))*t.so_phong
)
SELECT * INTO #TestQ06B FROM ket_qua;

-- Bài 110 | Đúng một cơ sở trên trung bình
INSERT @kq SELECT 110,N'Đúng một cơ sở trên trung bình',1,COUNT(*)
FROM #TestQ06B;

-- Bài 111 | Cầu Giấy đạt 90%
INSERT @kq SELECT 111,N'Cầu Giấy đạt 90%',90,MAX(ty_le)
FROM #TestQ06B WHERE branch_id=1 AND ty_le IS NOT NULL;

-- Bài 112 | 25/30 phòng đang thuê
INSERT @kq SELECT 112,N'25/30 phòng đang thuê',83.33,MAX(ty_le_chuoi)
FROM #TestQ06B;
DROP TABLE #TestQ06B;
SELECT bai AS Bai,'7' AS Buoc,'Q06' AS TruyVan,noi_dung AS BaiThu,mong_doi AS MongDoi,thuc_te AS ThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @kq ORDER BY bai;
GO


