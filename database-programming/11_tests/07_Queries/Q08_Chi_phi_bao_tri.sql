-- Bước 7 | Q08 | Chi phí sự cố đã hoàn thành theo loại lỗi và bên chịu phí
-- Chạy độc lập trên DEMO gốc. Chỉ tạo bảng tạm trong phiên hiện tại.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @branch_id bigint=NULL,@from date='20260101',@until date='20270101';
-- Khoảng báo cáo tính từ @from đến trước @until.
IF @from IS NULL OR @until IS NULL OR @from>=@until THROW 50708,N'Khoảng thời gian không hợp lệ.',1;
DECLARE @kq TABLE (bai int, noi_dung nvarchar(180), mong_doi decimal(38,2), thuc_te decimal(38,2));

DROP TABLE IF EXISTS #TestQ08;
;WITH ket_qua AS (
SELECT GROUPING(t.category) AS la_tong,
       CASE WHEN GROUPING(t.category)=1 THEN N'Tổng cộng' ELSE t.category END AS loai_loi,
       COUNT_BIG(*) AS so_phieu,
       COALESCE(SUM(CASE WHEN t.payer_type='OWNER' THEN t.repair_cost ELSE 0 END),0) AS chu_tra,
       COALESCE(SUM(CASE WHEN t.payer_type='TENANT' THEN t.repair_cost ELSE 0 END),0) AS khach_tra,
       COALESCE(SUM(t.repair_cost),0) AS tong_phi
FROM dbo.maintenance_tickets t JOIN dbo.rooms r ON r.id=t.room_id
WHERE t.status='RESOLVED' AND t.resolved_at>=@from AND t.resolved_at<@until
  AND (@branch_id IS NULL OR r.branch_id=@branch_id)
GROUP BY ROLLUP(t.category)
)
SELECT * INTO #TestQ08 FROM ket_qua;

-- Bài 119 | Không tính phiếu chờ
INSERT @kq SELECT 119,N'Không tính phiếu chờ',1,SUM(CASE WHEN la_tong=0 THEN so_phieu ELSE 0 END)
FROM #TestQ08;

-- Bài 120 | Phí nước chủ trọ chịu
INSERT @kq SELECT 120,N'Phí nước chủ trọ chịu',150000,MAX(chu_tra)
FROM #TestQ08 WHERE loai_loi=N'Nước' AND chu_tra IS NOT NULL;

-- Bài 121 | Dòng tổng không nhân đôi
INSERT @kq SELECT 121,N'Dòng tổng không nhân đôi',150000,SUM(CASE WHEN la_tong=1 THEN tong_phi ELSE 0 END)
FROM #TestQ08;
DROP TABLE #TestQ08;

-- Thêm khoản sửa chữa do khách trả trong bảng tạm.
DROP TABLE IF EXISTS #PhiQ08;
SELECT room_id,category,status,resolved_at,payer_type,repair_cost INTO #PhiQ08 FROM dbo.maintenance_tickets;
INSERT #PhiQ08 VALUES(1,N'Điện','RESOLVED','20261210','TENANT',90000);

DROP TABLE IF EXISTS #TestQ08B;
;WITH ket_qua AS (
SELECT GROUPING(t.category) AS la_tong,
       CASE WHEN GROUPING(t.category)=1 THEN N'Tổng cộng' ELSE t.category END AS loai_loi,
       COUNT_BIG(*) AS so_phieu,
       COALESCE(SUM(CASE WHEN t.payer_type='OWNER' THEN t.repair_cost ELSE 0 END),0) AS chu_tra,
       COALESCE(SUM(CASE WHEN t.payer_type='TENANT' THEN t.repair_cost ELSE 0 END),0) AS khach_tra,
       COALESCE(SUM(t.repair_cost),0) AS tong_phi
FROM #PhiQ08 t JOIN dbo.rooms r ON r.id=t.room_id
WHERE t.status='RESOLVED' AND t.resolved_at>=@from AND t.resolved_at<@until
  AND (@branch_id IS NULL OR r.branch_id=@branch_id)
GROUP BY ROLLUP(t.category)
)
SELECT * INTO #TestQ08B FROM ket_qua;

-- Bài 122 | Tách được phí khách chịu
INSERT @kq SELECT 122,N'Tách được phí khách chịu',90000,SUM(CASE WHEN la_tong=1 THEN khach_tra ELSE 0 END)
FROM #TestQ08B;

-- Bài 123 | Tổng cả hai bên
INSERT @kq SELECT 123,N'Tổng cả hai bên',240000,SUM(CASE WHEN la_tong=1 THEN tong_phi ELSE 0 END)
FROM #TestQ08B;
DROP TABLE #TestQ08B;
DROP TABLE #PhiQ08;
SELECT bai AS Bai,'7' AS Buoc,'Q08' AS TruyVan,noi_dung AS BaiThu,mong_doi AS MongDoi,thuc_te AS ThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @kq ORDER BY bai;
GO


