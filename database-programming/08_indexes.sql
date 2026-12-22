-- Ngô Hồng Xuân Chiến • Bước 8 • SQL Server 2019+
-- F5 cả file. Giữ nguyên khóa và chỉ mục UNIQUE của nhóm.
-- INCLUDE lưu thêm dữ liệu ở tầng lá, không thay đổi thứ tự khóa tìm kiếm.
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
IF DB_NAME()<>N'QuanLyChuoiNhaTro' OR @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0
    THROW 50800,N'Chọn đúng CSDL và mở tab riêng không có giao dịch.',1;
BEGIN TRY
    BEGIN TRANSACTION;

    -- 8.1 | Hợp đồng theo phòng và trạng thái • Q01, Q02
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.contracts') AND name=N'IX_Contracts_Room_Status')
        CREATE NONCLUSTERED INDEX IX_Contracts_Room_Status
        ON dbo.contracts (room_id,status)
        INCLUDE (tenant_id,contract_no);

    -- Nếu đã có chỉ mục cùng tên nhưng sai cấu trúc, dừng và giữ nguyên bản cũ.
    IF NOT EXISTS (
        SELECT i.index_id FROM sys.indexes i
        JOIN sys.index_columns ic ON ic.object_id=i.object_id AND ic.index_id=i.index_id
        JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id
        WHERE i.object_id=OBJECT_ID(N'dbo.contracts') AND i.name=N'IX_Contracts_Room_Status'
        AND i.type=2 AND i.is_disabled=0 AND i.has_filter=0 AND i.is_unique=0 AND i.is_hypothetical=0
        GROUP BY i.index_id
        HAVING STRING_AGG(CASE WHEN ic.key_ordinal>0 THEN ','+c.name ELSE '' END,'') WITHIN GROUP (ORDER BY ic.key_ordinal)=',room_id,status'
           AND MAX(CONVERT(int,ic.is_descending_key))=0
           AND SUM(CASE WHEN ic.is_included_column=1 AND c.name IN ('tenant_id','contract_no') THEN 1 ELSE 0 END)=2 AND SUM(CONVERT(int,ic.is_included_column))=2)
        THROW 50801,N'Kiểm tra lại IX_Contracts_Room_Status.',1;

    -- 8.2 | Hóa đơn theo kỳ và trạng thái • Q02, Q03, Q05
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.invoices') AND name=N'IX_Invoices_BillingPeriod')
        CREATE NONCLUSTERED INDEX IX_Invoices_BillingPeriod
        ON dbo.invoices (billing_year,billing_month,status)
        INCLUDE (contract_id,invoice_no,total_amount,paid_amount,due_date,period_from);

    -- Nếu đã có chỉ mục cùng tên nhưng sai cấu trúc, dừng và giữ nguyên bản cũ.
    IF NOT EXISTS (
        SELECT i.index_id FROM sys.indexes i
        JOIN sys.index_columns ic ON ic.object_id=i.object_id AND ic.index_id=i.index_id
        JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id
        WHERE i.object_id=OBJECT_ID(N'dbo.invoices') AND i.name=N'IX_Invoices_BillingPeriod'
        AND i.type=2 AND i.is_disabled=0 AND i.has_filter=0 AND i.is_unique=0 AND i.is_hypothetical=0
        GROUP BY i.index_id
        HAVING STRING_AGG(CASE WHEN ic.key_ordinal>0 THEN ','+c.name ELSE '' END,'') WITHIN GROUP (ORDER BY ic.key_ordinal)=',billing_year,billing_month,status'
           AND MAX(CONVERT(int,ic.is_descending_key))=0
           AND SUM(CASE WHEN ic.is_included_column=1 AND c.name IN ('contract_id','invoice_no','total_amount','paid_amount','due_date','period_from') THEN 1 ELSE 0 END)=6 AND SUM(CONVERT(int,ic.is_included_column))=6)
        THROW 50802,N'Kiểm tra lại IX_Invoices_BillingPeriod.',1;

    -- 8.3 | Tiền thực thu theo thời gian • Q03, Q10
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.payments') AND name=N'IX_Payments_PaidAt')
        CREATE NONCLUSTERED INDEX IX_Payments_PaidAt
        ON dbo.payments (paid_at)
        INCLUDE (invoice_id,amount);

    -- Nếu đã có chỉ mục cùng tên nhưng sai cấu trúc, dừng và giữ nguyên bản cũ.
    IF NOT EXISTS (
        SELECT i.index_id FROM sys.indexes i
        JOIN sys.index_columns ic ON ic.object_id=i.object_id AND ic.index_id=i.index_id
        JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id
        WHERE i.object_id=OBJECT_ID(N'dbo.payments') AND i.name=N'IX_Payments_PaidAt'
        AND i.type=2 AND i.is_disabled=0 AND i.has_filter=0 AND i.is_unique=0 AND i.is_hypothetical=0
        GROUP BY i.index_id
        HAVING STRING_AGG(CASE WHEN ic.key_ordinal>0 THEN ','+c.name ELSE '' END,'') WITHIN GROUP (ORDER BY ic.key_ordinal)=',paid_at'
           AND MAX(CONVERT(int,ic.is_descending_key))=0
           AND SUM(CASE WHEN ic.is_included_column=1 AND c.name IN ('invoice_id','amount') THEN 1 ELSE 0 END)=2 AND SUM(CONVERT(int,ic.is_included_column))=2)
        THROW 50803,N'Kiểm tra lại IX_Payments_PaidAt.',1;

    -- 8.4 | Tiêu thụ điện nước theo kỳ và hợp đồng • Q04
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.meter_readings') AND name=N'IX_MeterReadings_Period')
        CREATE NONCLUSTERED INDEX IX_MeterReadings_Period
        ON dbo.meter_readings (billing_year,billing_month,contract_id)
        INCLUDE (elec_old,elec_new,water_old,water_new,elec_replaced_usage,water_replaced_usage);

    -- Nếu đã có chỉ mục cùng tên nhưng sai cấu trúc, dừng và giữ nguyên bản cũ.
    IF NOT EXISTS (
        SELECT i.index_id FROM sys.indexes i
        JOIN sys.index_columns ic ON ic.object_id=i.object_id AND ic.index_id=i.index_id
        JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id
        WHERE i.object_id=OBJECT_ID(N'dbo.meter_readings') AND i.name=N'IX_MeterReadings_Period'
        AND i.type=2 AND i.is_disabled=0 AND i.has_filter=0 AND i.is_unique=0 AND i.is_hypothetical=0
        GROUP BY i.index_id
        HAVING STRING_AGG(CASE WHEN ic.key_ordinal>0 THEN ','+c.name ELSE '' END,'') WITHIN GROUP (ORDER BY ic.key_ordinal)=',billing_year,billing_month,contract_id'
           AND MAX(CONVERT(int,ic.is_descending_key))=0
           AND SUM(CASE WHEN ic.is_included_column=1 AND c.name IN ('elec_old','elec_new','water_old','water_new','elec_replaced_usage','water_replaced_usage') THEN 1 ELSE 0 END)=6 AND SUM(CONVERT(int,ic.is_included_column))=6)
        THROW 50804,N'Kiểm tra lại IX_MeterReadings_Period.',1;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK;
    THROW;
END CATCH;
SELECT OBJECT_NAME(object_id) AS Bang,name AS ChiMuc,type_desc,is_disabled
FROM sys.indexes WHERE name IN ('IX_Contracts_Room_Status','IX_Invoices_BillingPeriod','IX_Payments_PaidAt','IX_MeterReadings_Period')
AND OBJECT_SCHEMA_NAME(object_id)='dbo' ORDER BY name;
GO


