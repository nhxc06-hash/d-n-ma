-- Bước 7 | Q02 | Chi tiết hóa đơn và từng lần thu tiền của một phòng
-- Chạy độc lập trên DEMO gốc. Chỉ tạo bảng tạm trong phiên hiện tại.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @branch_id bigint=1, @room_code varchar(20)='P201', @year int=2026, @month int=11;
-- Hai loại dòng riêng để 4 khoản phí và 2 phiếu thu không nhân thành 8 dòng.
-- Dùng cả số hợp đồng vì một phòng có thể đổi khách giữa tháng.
DECLARE @kq TABLE (bai int, noi_dung nvarchar(180), mong_doi decimal(38,2), thuc_te decimal(38,2));

DROP TABLE IF EXISTS #TestQ02;
;WITH hd AS (
    SELECT i.id, i.invoice_no, c.contract_no, i.status
    FROM dbo.rooms r JOIN dbo.contracts c ON c.room_id=r.id
    JOIN dbo.invoices i ON i.contract_id=c.id
    WHERE r.branch_id=@branch_id AND r.room_code=@room_code
      AND i.billing_year=@year AND i.billing_month=@month AND i.status<>'CANCELLED'
), chi_tiet AS (
    SELECT h.invoice_no,h.contract_no,h.status,1 AS nhom,l.line_no AS dong,
           l.line_type AS loai,l.description AS noi_dung,l.quantity,l.unit_price,
           l.line_amount AS phat_sinh,NULL AS ngay_thu,NULL AS da_thu
    FROM hd h JOIN dbo.invoice_lines l ON l.invoice_id=h.id
    UNION ALL
    SELECT h.invoice_no,h.contract_no,h.status,2,p.id,p.payment_method,p.receipt_no,
           NULL,NULL,NULL,p.paid_at,p.amount
    FROM hd h LEFT JOIN dbo.payments p ON p.invoice_id=h.id
    WHERE p.id IS NOT NULL
), ket_qua AS (
SELECT * FROM chi_tiet
)
SELECT * INTO #TestQ02 FROM ket_qua;

-- Bài 92 | Số dòng chi phí
INSERT @kq SELECT 92,N'Số dòng chi phí',4,SUM(CASE WHEN phat_sinh IS NOT NULL THEN 1 ELSE 0 END)
FROM #TestQ02;

-- Bài 93 | Số phiếu thu
INSERT @kq SELECT 93,N'Số phiếu thu',2,SUM(CASE WHEN da_thu IS NOT NULL THEN 1 ELSE 0 END)
FROM #TestQ02;

-- Bài 94 | Tổng tiền không nhân bản
INSERT @kq SELECT 94,N'Tổng tiền không nhân bản',4406000,SUM(COALESCE(phat_sinh,0))
FROM #TestQ02;

-- Bài 95 | Tổng thực thu
INSERT @kq SELECT 95,N'Tổng thực thu',4406000,SUM(COALESCE(da_thu,0))
FROM #TestQ02;

-- Bài 96 | Thu đợt hai trong tháng 12
INSERT @kq SELECT 96,N'Thu đợt hai trong tháng 12',1406000,SUM(CASE WHEN ngay_thu='20261203' THEN da_thu ELSE 0 END)
FROM #TestQ02;
DROP TABLE #TestQ02;
SELECT bai AS Bai,'7' AS Buoc,'Q02' AS TruyVan,noi_dung AS BaiThu,mong_doi AS MongDoi,thuc_te AS ThucTe,
       CASE WHEN mong_doi=thuc_te THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @kq ORDER BY bai;
GO


