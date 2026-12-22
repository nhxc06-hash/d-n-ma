-- Bước 7 | Q03 | Doanh thu từng cơ sở trong 12 tháng, kể cả tháng không phát sinh
-- Chạy độc lập trên DEMO gốc. Chỉ tạo bảng tạm trong phiên hiện tại.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @as_of date='20261231', @branch_id bigint=NULL;
-- Mốc là tháng cuối báo cáo. DEMO có thể chọn '20261231'.
DECLARE @end date=DATEADD(day,1,EOMONTH(@as_of));
DECLARE @start date=DATEADD(month,-12,@end);
DECLARE @kq TABLE (bai int, noi_dung nvarchar(180), mong_doi decimal(38,2), thuc_te decimal(38,2));

DROP TABLE IF EXISTS #TestQ03;
;WITH thang AS (
    SELECT DATEADD(month,n,@start) AS ky
    FROM (VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11)) v(n)
), dong_tien AS (
    SELECT r.branch_id,DATEFROMPARTS(i.billing_year,i.billing_month,1) AS ky,
           'B' AS loai,i.total_amount AS tien
    FROM dbo.invoices i JOIN dbo.contracts c ON c.id=i.contract_id
    JOIN dbo.rooms r ON r.id=c.room_id
    WHERE i.status<>'CANCELLED' AND i.period_from>=@start AND i.period_from<@end
    UNION ALL
    SELECT r.branch_id,DATEFROMPARTS(YEAR(p.paid_at),MONTH(p.paid_at),1),'P',p.amount
    FROM dbo.payments p JOIN dbo.invoices i ON i.id=p.invoice_id
    JOIN dbo.contracts c ON c.id=i.contract_id JOIN dbo.rooms r ON r.id=c.room_id
    WHERE i.status<>'CANCELLED' AND p.paid_at>=@start AND p.paid_at<@end
), ket_qua AS (
SELECT b.id AS branch_id,b.name AS co_so,t.ky,
       SUM(CASE WHEN d.loai='B' THEN d.tien ELSE 0 END) AS phat_sinh,
       SUM(CASE WHEN d.loai='P' THEN d.tien ELSE 0 END) AS thuc_thu
FROM dbo.branches b CROSS JOIN thang t
LEFT JOIN dong_tien d ON d.branch_id=b.id AND d.ky=t.ky
WHERE @branch_id IS NULL OR b.id=@branch_id
GROUP BY b.id,b.name,t.ky
)
SELECT * INTO #TestQ03 FROM ket_qua;

-- Bài 97 | 3 cơ sở × 12 tháng
INSERT @kq SELECT 97,N'3 cơ sở × 12 tháng',36,COUNT(*)
FROM #TestQ03;

-- Bài 98 | Phát sinh tháng 11
INSERT @kq SELECT 98,N'Phát sinh tháng 11',108967800,SUM(CASE WHEN ky='20261101' THEN phat_sinh ELSE 0 END)
FROM #TestQ03;

-- Bài 99 | Thu tháng 11
INSERT @kq SELECT 99,N'Thu tháng 11',48000000,SUM(CASE WHEN ky='20261101' THEN thuc_thu ELSE 0 END)
FROM #TestQ03;

-- Bài 100 | Thu sang tháng 12
INSERT @kq SELECT 100,N'Thu sang tháng 12',12092200,SUM(CASE WHEN ky='20261201' THEN thuc_thu ELSE 0 END)
FROM #TestQ03;

-- Bài 101 | Tổng thực thu 12 tháng
INSERT @kq SELECT 101,N'Tổng thực thu 12 tháng',495963400,SUM(thuc_thu)
FROM #TestQ03;
DROP TABLE #TestQ03;
SELECT bai AS Bai,'7' AS Buoc,'Q03' AS TruyVan,noi_dung AS BaiThu,mong_doi AS MongDoi,thuc_te AS ThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @kq ORDER BY bai;
GO


