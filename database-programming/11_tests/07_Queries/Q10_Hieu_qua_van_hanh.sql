-- Bước 7 | Q10 | Lợi nhuận gộp vận hành từng tháng và cơ sở
-- Chạy độc lập trên DEMO gốc. Chỉ tạo bảng tạm trong phiên hiện tại.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @branch_id bigint=NULL,@from date='20260101',@until date='20270101';
-- Chọn ngày đầu tháng, không gồm @until. Chỉ tiêu chính = phát sinh trừ toàn bộ phí sửa chữa.
-- Hiển thị thêm thực thu để đối chiếu. Không tính cọc hoặc cộng lại phụ thu đã nằm trong hóa đơn.
IF @from IS NULL OR @until IS NULL OR @from>=@until OR DAY(@from)<>1 OR DAY(@until)<>1
    THROW 50710,N'Chọn hai đầu tháng theo thứ tự tăng dần.',1;
DECLARE @kq TABLE (bai int, noi_dung nvarchar(180), mong_doi decimal(38,2), thuc_te decimal(38,2));

DROP TABLE IF EXISTS #TestQ10;
;WITH doanh_thu AS (
    SELECT branch_id,DATEFROMPARTS(revenue_year,revenue_month,1) AS ky,
           total_billed AS phat_sinh,total_collected AS thuc_thu
    FROM dbo.v_MonthlyBranchRevenue
    WHERE (@branch_id IS NULL OR branch_id=@branch_id)
      AND DATEFROMPARTS(revenue_year,revenue_month,1)>=@from
      AND DATEFROMPARTS(revenue_year,revenue_month,1)<@until
), sua_chua AS (
    SELECT r.branch_id,DATEFROMPARTS(YEAR(t.resolved_at),MONTH(t.resolved_at),1) AS ky,
           SUM(t.repair_cost) AS chi_phi
    FROM dbo.maintenance_tickets t JOIN dbo.rooms r ON r.id=t.room_id
    WHERE t.status='RESOLVED' AND t.resolved_at>=@from AND t.resolved_at<@until
      AND (@branch_id IS NULL OR r.branch_id=@branch_id)
    GROUP BY r.branch_id,DATEFROMPARTS(YEAR(t.resolved_at),MONTH(t.resolved_at),1)
), bao_cao AS (
    SELECT COALESCE(d.branch_id,s.branch_id) AS branch_id,COALESCE(d.ky,s.ky) AS ky,
           COALESCE(d.phat_sinh,0) AS phat_sinh,COALESCE(d.thuc_thu,0) AS thuc_thu,
           COALESCE(s.chi_phi,0) AS chi_phi
    FROM doanh_thu d FULL OUTER JOIN sua_chua s ON s.branch_id=d.branch_id AND s.ky=d.ky
), ket_qua AS (
SELECT b.name AS co_so,k.*,k.phat_sinh-k.chi_phi AS loi_nhuan_gop
FROM bao_cao k JOIN dbo.branches b ON b.id=k.branch_id
)
SELECT * INTO #TestQ10 FROM ket_qua;

-- Bài 129 | Doanh thu không gồm tiền cọc
INSERT @kq SELECT 129,N'Doanh thu không gồm tiền cọc',544839000,SUM(phat_sinh)
FROM #TestQ10;

-- Bài 130 | Thực thu
INSERT @kq SELECT 130,N'Thực thu',495963400,SUM(thuc_thu)
FROM #TestQ10;

-- Bài 131 | Lợi nhuận sau sửa chữa
INSERT @kq SELECT 131,N'Lợi nhuận sau sửa chữa',544689000,SUM(loi_nhuan_gop)
FROM #TestQ10;

-- Bài 132 | Giữ tháng chỉ có phí sửa chữa
INSERT @kq SELECT 132,N'Giữ tháng chỉ có phí sửa chữa',-150000,MAX(loi_nhuan_gop)
FROM #TestQ10 WHERE ky='20261201' AND branch_id=3 AND loi_nhuan_gop IS NOT NULL;

-- Bài 133 | Giữ tháng chỉ có thu nợ
INSERT @kq SELECT 133,N'Giữ tháng chỉ có thu nợ',12092200,MAX(thuc_thu)
FROM #TestQ10 WHERE ky='20261201' AND branch_id=1 AND thuc_thu IS NOT NULL;
DROP TABLE #TestQ10;
SELECT bai AS Bai,'7' AS Buoc,'Q10' AS TruyVan,noi_dung AS BaiThu,mong_doi AS MongDoi,thuc_te AS ThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @kq ORDER BY bai;
GO


