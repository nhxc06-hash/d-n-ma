-- Bước 7 | Q07 | Đối soát tiền cọc theo cơ sở
-- Chạy độc lập trên DEMO gốc. Chỉ tạo bảng tạm trong phiên hiện tại.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @branch_id bigint=NULL;
-- Mỗi hợp đồng được cộng một lần, không nối người ở ghép hoặc dịch vụ.
DECLARE @kq TABLE (bai int, noi_dung nvarchar(180), mong_doi decimal(38,2), thuc_te decimal(38,2));

DROP TABLE IF EXISTS #TestQ07;
;WITH quy AS (
    SELECT b.id AS branch_id,b.name AS co_so,
        SUM(COALESCE(c.deposit_amount,0)) AS da_nhan,
        SUM(CASE WHEN c.status='ACTIVE' THEN c.deposit_amount ELSE 0 END) AS dang_giu,
        SUM(CASE WHEN c.status='TERMINATED' THEN c.deposit_deduction ELSE 0 END) AS khau_tru,
        SUM(CASE WHEN c.status='TERMINATED' THEN c.refund_amount ELSE 0 END) AS da_hoan
    FROM dbo.branches b LEFT JOIN dbo.rooms r ON r.branch_id=b.id
    LEFT JOIN dbo.contracts c ON c.room_id=r.id
    WHERE @branch_id IS NULL OR b.id=@branch_id
    GROUP BY b.id,b.name
), ket_qua AS (
SELECT *,da_nhan-dang_giu-khau_tru-da_hoan AS chenh_lech FROM quy
)
SELECT * INTO #TestQ07 FROM ket_qua;

-- Bài 113 | Mỗi cơ sở giữ 28 triệu
INSERT @kq SELECT 113,N'Mỗi cơ sở giữ 28 triệu',3,SUM(CASE WHEN dang_giu=28000000 THEN 1 ELSE 0 END)
FROM #TestQ07;

-- Bài 114 | Đã nhận toàn chuỗi
INSERT @kq SELECT 114,N'Đã nhận toàn chuỗi',84000000,SUM(da_nhan)
FROM #TestQ07;

-- Bài 115 | Quỹ cân bằng
INSERT @kq SELECT 115,N'Quỹ cân bằng',0,SUM(ABS(chenh_lech))
FROM #TestQ07;
DROP TABLE #TestQ07;

-- Giả lập thanh lý hợp đồng 1 trên bản sao tạm.
DROP TABLE IF EXISTS #CocQ07;
SELECT room_id,status,deposit_amount,deposit_deduction,refund_amount,id AS ma INTO #CocQ07 FROM dbo.contracts;
UPDATE #CocQ07 SET status='TERMINATED',deposit_deduction=500000,refund_amount=3000000 WHERE ma=1;

DROP TABLE IF EXISTS #TestQ07B;
;WITH quy AS (
    SELECT b.id AS branch_id,b.name AS co_so,
        SUM(COALESCE(c.deposit_amount,0)) AS da_nhan,
        SUM(CASE WHEN c.status='ACTIVE' THEN c.deposit_amount ELSE 0 END) AS dang_giu,
        SUM(CASE WHEN c.status='TERMINATED' THEN c.deposit_deduction ELSE 0 END) AS khau_tru,
        SUM(CASE WHEN c.status='TERMINATED' THEN c.refund_amount ELSE 0 END) AS da_hoan
    FROM dbo.branches b LEFT JOIN dbo.rooms r ON r.branch_id=b.id
    LEFT JOIN #CocQ07 c ON c.room_id=r.id
    WHERE @branch_id IS NULL OR b.id=@branch_id
    GROUP BY b.id,b.name
), ket_qua AS (
SELECT *,da_nhan-dang_giu-khau_tru-da_hoan AS chenh_lech FROM quy
)
SELECT * INTO #TestQ07B FROM ket_qua;

-- Bài 116 | Hoàn cọc sau khấu trừ
INSERT @kq SELECT 116,N'Hoàn cọc sau khấu trừ',3000000,SUM(da_hoan)
FROM #TestQ07B;

-- Bài 117 | Quỹ sau thanh lý
INSERT @kq SELECT 117,N'Quỹ sau thanh lý',80500000,SUM(dang_giu)
FROM #TestQ07B;

-- Bài 118 | Đối soát sau thanh lý
INSERT @kq SELECT 118,N'Đối soát sau thanh lý',0,SUM(ABS(chenh_lech))
FROM #TestQ07B;
DROP TABLE #TestQ07B;
DROP TABLE #CocQ07;
SELECT bai AS Bai,'7' AS Buoc,'Q07' AS TruyVan,noi_dung AS BaiThu,mong_doi AS MongDoi,thuc_te AS ThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @kq ORDER BY bai;
GO


