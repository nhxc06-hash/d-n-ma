-- Bước 7 | Q05 | Công nợ quá hạn hiện còn theo khách, phòng và hóa đơn
-- Chạy độc lập trên DEMO gốc. Chỉ tạo bảng tạm trong phiên hiện tại.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @as_of date='20261220',@branch_id bigint=NULL;
-- Dùng số dư hiện tại. @as_of là ngày tính số ngày trễ, không phục dựng lịch sử thu.
DECLARE @kq TABLE (bai int, noi_dung nvarchar(180), mong_doi decimal(38,2), thuc_te decimal(38,2));

DROP TABLE IF EXISTS #TestQ05;
;WITH ket_qua AS (
SELECT r.branch_id,r.room_code,t.full_name,t.phone,i.invoice_no,i.due_date,
       DATEDIFF(day,i.due_date,@as_of) AS ngay_tre,
       SUM(i.total_amount-i.paid_amount) AS con_no
FROM dbo.invoices i JOIN dbo.contracts c ON c.id=i.contract_id
JOIN dbo.rooms r ON r.id=c.room_id JOIN dbo.tenants t ON t.id=c.tenant_id
WHERE i.status NOT IN ('PAID','CANCELLED') AND i.due_date<@as_of
  AND (@branch_id IS NULL OR r.branch_id=@branch_id)
GROUP BY r.branch_id,r.room_code,t.full_name,t.phone,i.invoice_no,i.due_date
HAVING SUM(i.total_amount-i.paid_amount)>0
)
SELECT * INTO #TestQ05 FROM ket_qua;

-- Bài 106 | Hóa đơn quá hạn
INSERT @kq SELECT 106,N'Hóa đơn quá hạn',16,COUNT(*)
FROM #TestQ05;

-- Bài 107 | Tổng nợ
INSERT @kq SELECT 107,N'Tổng nợ',48875600,SUM(con_no)
FROM #TestQ05;

-- Bài 108 | Đến 20/12 trễ 15 ngày
INSERT @kq SELECT 108,N'Đến 20/12 trễ 15 ngày',16,SUM(CASE WHEN ngay_tre=15 THEN 1 ELSE 0 END)
FROM #TestQ05;
DROP TABLE #TestQ05;
SELECT bai AS Bai,'7' AS Buoc,'Q05' AS TruyVan,noi_dung AS BaiThu,mong_doi AS MongDoi,thuc_te AS ThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @kq ORDER BY bai;
GO


