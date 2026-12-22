-- Bước 7 | Q04 | Top 10 phòng theo từng loại điện, nước trong kỳ
-- Chạy độc lập trên DEMO gốc. Chỉ tạo bảng tạm trong phiên hiện tại.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @year int=2026,@month int=11,@branch_id bigint=NULL;
-- Không cộng kWh với m³. Khi bằng nhau, ưu tiên ID nhỏ để mỗi danh sách có tối đa 10 phòng.
DECLARE @kq TABLE (bai int, noi_dung nvarchar(180), mong_doi decimal(38,2), thuc_te decimal(38,2));

DROP TABLE IF EXISTS #TestQ04;
;WITH dung AS (
    SELECT r.branch_id,r.id,r.room_code,
           SUM(m.elec_new-m.elec_old+m.elec_replaced_usage) AS dien,
           SUM(m.water_new-m.water_old+m.water_replaced_usage) AS nuoc
    FROM dbo.meter_readings m JOIN dbo.contracts c ON c.id=m.contract_id
    JOIN dbo.rooms r ON r.id=c.room_id
    WHERE m.billing_year=@year AND m.billing_month=@month
      AND (@branch_id IS NULL OR r.branch_id=@branch_id)
    GROUP BY r.branch_id,r.id,r.room_code
), hang AS (
    SELECT d.branch_id,d.room_code,v.loai,v.don_vi,v.luong,
           ROW_NUMBER() OVER(PARTITION BY v.loai ORDER BY v.luong DESC,d.id) AS vi_tri,
           RANK() OVER(PARTITION BY d.branch_id,v.loai ORDER BY v.luong DESC) AS hang_tai_co_so
    FROM dung d CROSS APPLY (VALUES('ELECTRIC',N'kWh',d.dien),('WATER',N'm³',d.nuoc)) v(loai,don_vi,luong)
), ket_qua AS (
SELECT * FROM hang WHERE vi_tri<=10
)
SELECT * INTO #TestQ04 FROM ket_qua;

-- Bài 102 | Hai danh sách 10 phòng
INSERT @kq SELECT 102,N'Hai danh sách 10 phòng',20,COUNT(*)
FROM #TestQ04;

-- Bài 103 | P224 đứng đầu điện
INSERT @kq SELECT 103,N'P224 đứng đầu điện',143,MAX(luong)
FROM #TestQ04 WHERE loai='ELECTRIC' AND vi_tri=1 AND room_code='P224' AND luong IS NOT NULL;

-- Bài 104 | Nước cao nhất
INSERT @kq SELECT 104,N'Nước cao nhất',16,MAX(luong)
FROM #TestQ04 WHERE loai='WATER' AND luong IS NOT NULL;

-- Bài 105 | Đủ 10 phòng nước
INSERT @kq SELECT 105,N'Đủ 10 phòng nước',10,SUM(CASE WHEN loai='WATER' THEN 1 ELSE 0 END)
FROM #TestQ04;
DROP TABLE #TestQ04;
SELECT bai AS Bai,'7' AS Buoc,'Q04' AS TruyVan,noi_dung AS BaiThu,mong_doi AS MongDoi,thuc_te AS ThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @kq ORDER BY bai;
GO


