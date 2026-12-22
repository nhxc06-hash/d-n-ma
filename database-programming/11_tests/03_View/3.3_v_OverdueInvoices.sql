-- Bước 3.3 | Hóa đơn quá hạn | dbo.v_OverdueInvoices
-- Bài 9–10 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
USE QuanLyChuoiNhaTro;
SET NOCOUNT ON;
DECLARE @checks TABLE(stt int, buoc varchar(8), doi_tuong sysname, test nvarchar(120), expected decimal(38,2), actual decimal(38,2));
-- Bài 9 | Số hóa đơn quá hạn
INSERT @checks VALUES (9,'3.3',N'v_OverdueInvoices',N'Số hóa đơn quá hạn',
    (SELECT COUNT(*) FROM dbo.invoices WHERE due_date<CONVERT(date,GETDATE()) AND status<>'CANCELLED' AND paid_amount<total_amount),
    (SELECT COUNT(*) FROM dbo.v_OverdueInvoices));

-- Bài 10 | Tổng nợ quá hạn
INSERT @checks VALUES (10,'3.3',N'v_OverdueInvoices',N'Tổng nợ quá hạn',
    (SELECT COALESCE(SUM(total_amount-paid_amount),0) FROM dbo.invoices WHERE due_date<CONVERT(date,GETDATE()) AND status<>'CANCELLED' AND paid_amount<total_amount),
    (SELECT COALESCE(SUM(remaining_debt),0) FROM dbo.v_OverdueInvoices));


SELECT stt AS Bai, buoc AS Buoc, N'View' AS Loai, doi_tuong AS DoiTuong, test AS BaiThu, expected AS MongDoi, actual AS ThucTe,
    CASE WHEN actual=expected OR (expected IS NULL AND actual IS NULL)
         THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @checks ORDER BY stt;
GO
