-- 8.2 • Hóa đơn theo kỳ và trạng thái • Q02, Q03, Q05
-- Chạy riêng sau 08_indexes.sql. Không xóa hoặc tắt chỉ mục.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @obj int=OBJECT_ID(N'dbo.invoices'),@ix int,
        @keys nvarchar(500),@included nvarchar(500),@desc int,@match bit=0;
SELECT @ix=index_id FROM sys.indexes WHERE object_id=@obj AND name=N'IX_Invoices_BillingPeriod';
SELECT @keys=STRING_AGG(c.name,',') WITHIN GROUP (ORDER BY ic.key_ordinal),
       @desc=MAX(CONVERT(int,ic.is_descending_key))
FROM sys.indexes i
    JOIN sys.index_columns ic ON ic.object_id=i.object_id AND ic.index_id=i.index_id
    JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id
    WHERE i.object_id=OBJECT_ID(N'dbo.invoices') AND i.name=N'IX_Invoices_BillingPeriod' AND ic.key_ordinal>0;
SELECT @included=STRING_AGG(c.name,',') WITHIN GROUP (ORDER BY c.name)
FROM sys.indexes i
    JOIN sys.index_columns ic ON ic.object_id=i.object_id AND ic.index_id=i.index_id
    JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id
    WHERE i.object_id=OBJECT_ID(N'dbo.invoices') AND i.name=N'IX_Invoices_BillingPeriod' AND ic.is_included_column=1;

-- Ép hai đường đọc chỉ để đối soát. ID là khóa chính nên EXCEPT không gộp mất bản ghi.
-- Dùng SQL động để vẫn báo FAIL khi chưa tạo chỉ mục.
IF EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=@obj AND index_id=@ix
          AND is_disabled=0 AND is_hypothetical=0 AND has_filter=0)
BEGIN
    EXEC sys.sp_executesql N'
    SELECT id,contract_id,invoice_no,total_amount,paid_amount,due_date
    INTO #base FROM dbo.invoices WITH (INDEX(1))
    WHERE billing_year=2026 AND billing_month=11 AND status=''UNPAID'';
    SELECT id,contract_id,invoice_no,total_amount,paid_amount,due_date
    INTO #indexed FROM dbo.invoices WITH (INDEX(IX_Invoices_BillingPeriod))
    WHERE billing_year=2026 AND billing_month=11 AND status=''UNPAID'';
    IF EXISTS(SELECT 1 FROM #base)
       AND NOT EXISTS(SELECT * FROM #base EXCEPT SELECT * FROM #indexed)
       AND NOT EXISTS(SELECT * FROM #indexed EXCEPT SELECT * FROM #base)
        SET @ok=1;',N'@ok bit OUTPUT',@ok=@match OUTPUT;
END;

DECLARE @tests TABLE(bai int,noi_dung nvarchar(150),dat bit);
-- Bài 139 | Đúng tên và bảng
INSERT @tests SELECT 139,N'Đúng tên và bảng',CASE WHEN @ix IS NOT NULL THEN 1 ELSE 0 END;
-- Bài 140 | Nonclustered, đang bật, không lọc, không UNIQUE
INSERT @tests SELECT 140,N'Nonclustered, đang bật, không lọc, không UNIQUE',CASE WHEN EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=@obj AND index_id=@ix AND type=2 AND is_disabled=0 AND is_hypothetical=0 AND is_unique=0 AND has_filter=0) THEN 1 ELSE 0 END;
-- Bài 141 | Khóa đúng thứ tự tăng dần
INSERT @tests SELECT 141,N'Khóa đúng thứ tự tăng dần',CASE WHEN @keys='billing_year,billing_month,status' AND @desc=0 THEN 1 ELSE 0 END;
-- Bài 142 | Đủ và đúng các cột INCLUDE
INSERT @tests SELECT 142,N'Đủ và đúng các cột INCLUDE',CASE WHEN @included='contract_id,due_date,invoice_no,paid_amount,period_from,total_amount' THEN 1 ELSE 0 END;
-- Bài 143 | Hai cách đọc trả về cùng dữ liệu mẫu
INSERT @tests SELECT 143,N'Hai cách đọc trả về cùng dữ liệu mẫu',CASE WHEN @match=1 THEN 1 ELSE 0 END;
SELECT bai AS Bai,'8.2' AS Buoc,'IX_Invoices_BillingPeriod' AS ChiMuc,noi_dung AS BaiThu,
       CASE WHEN dat=1 THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @tests ORDER BY bai;

-- Đo tự nhiên, không ép chỉ mục. Trong SSMS bật Ctrl+M trước F5 để xem kế hoạch thực thi.
SET STATISTICS IO ON;
SELECT id,contract_id,invoice_no,total_amount,paid_amount,due_date
FROM dbo.invoices
WHERE billing_year=2026 AND billing_month=11 AND status='UNPAID';
SET STATISTICS IO OFF;
GO

