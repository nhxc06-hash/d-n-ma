SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
USE QuanLyChuoiNhaTro;
GO

-- ==========================================
-- TRIGGERS - QUẢN LÝ CHUỖI NHÀ TRỌ
-- ==========================================

-- ==========================================
-- TRIGGER 1: Chống trùng thời gian giá phòng
-- Quy tắc nghiệp vụ BR05
-- ==========================================

CREATE OR ALTER TRIGGER dbo.trg_PreventOverlappingRoomRates
ON dbo.room_rates
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra khoảng thời gian bị chồng lấn
    IF EXISTS
    (
        SELECT 1
        FROM inserted i

        INNER JOIN dbo.room_rates r
            WITH (UPDLOCK, HOLDLOCK)
            ON i.branch_id = r.branch_id
            AND i.room_type_id = r.room_type_id
            AND i.id <> r.id

        WHERE
            (r.valid_to IS NULL
                OR i.valid_from < r.valid_to)

            AND

            (i.valid_to IS NULL
                OR r.valid_from < i.valid_to)
    )
    BEGIN
        THROW 50001,
            N'Thời gian áp dụng giá phòng bị trùng!',
            1;
    END;
END;
GO

-- ==========================================
-- TRIGGER 2: Chống trùng thời gian giá điện nước
-- Quy tắc nghiệp vụ BR05
-- ==========================================

CREATE OR ALTER TRIGGER dbo.trg_PreventOverlappingUtilityRates
ON dbo.utility_rates
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra khoảng thời gian bị chồng lấn
    IF EXISTS
    (
        SELECT 1
        FROM inserted i

        INNER JOIN dbo.utility_rates r
            WITH (UPDLOCK, HOLDLOCK)
            ON i.branch_id = r.branch_id
            AND i.utility_type = r.utility_type
            AND i.id <> r.id

        WHERE
            (r.valid_to IS NULL
                OR i.valid_from < r.valid_to)

            AND

            (i.valid_to IS NULL
                OR r.valid_from < i.valid_to)
    )
    BEGIN
        THROW 50002,
            N'Thời gian áp dụng giá điện nước bị trùng!',
            1;
    END;
END;
GO

-- ==========================================
-- TRIGGER 3: Tự động cập nhật thanh toán
-- và trạng thái hóa đơn
-- Quy tắc nghiệp vụ BR09
-- ==========================================

CREATE OR ALTER TRIGGER dbo.trg_SyncInvoicePaidAmount
ON dbo.payments
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Lưu danh sách hóa đơn cần cập nhật
    DECLARE @InvoiceTotals TABLE
    (
        invoice_id BIGINT PRIMARY KEY,
        total_amount DECIMAL(18,0),
        total_paid DECIMAL(38,0),
        invoice_status VARCHAR(20)
    );

    -- Khóa các hóa đơn liên quan
    -- và tính tổng tiền đã thanh toán
    INSERT INTO @InvoiceTotals
    (
        invoice_id,
        total_amount,
        total_paid,
        invoice_status
    )
    SELECT
        i.id,
        i.total_amount,
        SUM(p.amount),
        i.status
    FROM dbo.invoices i WITH (UPDLOCK, HOLDLOCK)

    INNER JOIN dbo.payments p
        ON i.id = p.invoice_id

    WHERE i.id IN
    (
        SELECT invoice_id
        FROM inserted
    )

    GROUP BY
        i.id,
        i.total_amount,
        i.status;

    -- Không cho thanh toán hóa đơn đã hủy
    IF EXISTS
    (
        SELECT 1
        FROM @InvoiceTotals
        WHERE invoice_status = 'CANCELLED'
    )
    BEGIN
        THROW 50003,
            N'Không thể thanh toán hóa đơn đã hủy!',
            1;
    END;

    -- Kiểm tra thanh toán vượt số tiền hóa đơn
    IF EXISTS
    (
        SELECT 1
        FROM @InvoiceTotals
        WHERE total_paid > total_amount
    )
    BEGIN
        THROW 50004,
            N'Số tiền thanh toán vượt quá tổng hóa đơn!',
            1;
    END;

    -- Cập nhật số tiền đã trả và trạng thái
    UPDATE i
    SET
        i.paid_amount = t.total_paid,

        i.status =
            CASE
                WHEN t.total_paid = 0
                    THEN 'UNPAID'

                WHEN t.total_paid < t.total_amount
                    THEN 'PARTIALLY_PAID'

                ELSE 'PAID'
            END

    FROM dbo.invoices i
    INNER JOIN @InvoiceTotals t
        ON i.id = t.invoice_id;

END;
GO

-- ==========================================
-- TRIGGER 4: Bảo vệ phiếu thu
-- Quy tắc nghiệp vụ BR12
-- ==========================================

CREATE OR ALTER TRIGGER dbo.trg_ProtectPayments
ON dbo.payments
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Không xử lý nếu không có bản ghi bị tác động
    IF NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    -- Ngăn sửa phiếu thu
    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        THROW 50005,
            N'Không được phép sửa phiếu thu đã phát sinh!',
            1;
    END;

    -- Ngăn xóa phiếu thu
    ELSE
    BEGIN
        THROW 50006,
            N'Không được phép xóa phiếu thu đã phát sinh!',
            1;
    END;
END;
GO

-- ==========================================
-- TRIGGER 5: Bảo vệ hóa đơn
-- Quy tắc nghiệp vụ BR08, BR12
-- ==========================================

CREATE OR ALTER TRIGGER dbo.trg_ProtectInvoices
ON dbo.invoices
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Không có bản ghi bị tác động
    IF NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    -- 1. Ngăn xóa hóa đơn
    IF NOT EXISTS (SELECT 1 FROM inserted)
    BEGIN
        THROW 50007,
            N'Không được phép xóa hóa đơn!',
            1;
    END;

    -- 2. Ngăn sửa thông tin hóa đơn đã phát hành
    IF UPDATE(total_amount)
        OR UPDATE(invoice_no)
        OR UPDATE(contract_id)
        OR UPDATE(billing_month)
        OR UPDATE(billing_year)
        OR UPDATE(period_from)
        OR UPDATE(period_to)
        OR UPDATE(issued_at)
        OR UPDATE(due_date)
    BEGIN
        THROW 50008,
            N'Không được sửa thông tin hóa đơn đã phát hành!',
            1;
    END;

    -- 3. Ngăn sửa hóa đơn đã hủy
    IF EXISTS
    (
        SELECT 1
        FROM deleted
        WHERE status = 'CANCELLED'
    )
    BEGIN
        THROW 50009,
            N'Không được sửa hóa đơn đã hủy!',
            1;
    END;

    -- 4. Ngăn hủy hóa đơn đã thu tiền
    IF EXISTS
    (
        SELECT 1
        FROM inserted i
        INNER JOIN deleted d
            ON i.id = d.id
        WHERE i.status = 'CANCELLED'
            AND (
                d.paid_amount > 0
                OR EXISTS
                (
                    SELECT 1
                    FROM dbo.payments p
                    WHERE p.invoice_id = d.id
                )
            )
    )
    BEGIN
        THROW 50011,
            N'Không thể hủy hóa đơn đã thu tiền!',
            1;
    END;

    -- 5. Chỉ cho Trigger 5.3 cập nhật tiền đã trả
    IF UPDATE(paid_amount)
        AND TRIGGER_NESTLEVEL(
            OBJECT_ID('dbo.trg_SyncInvoicePaidAmount'),
            'AFTER',
            'DML'
        ) = 0
    BEGIN
        THROW 50012,
            N'Không được sửa trực tiếp số tiền đã thanh toán!',
            1;
    END;

    -- 6. Ngăn tự ý thay đổi trạng thái thanh toán
    IF TRIGGER_NESTLEVEL(
        OBJECT_ID('dbo.trg_SyncInvoicePaidAmount'),
        'AFTER',
        'DML'
    ) = 0
    AND EXISTS
    (
        SELECT 1
        FROM inserted i
        INNER JOIN deleted d
            ON i.id = d.id
        WHERE i.status <> d.status
          AND NOT (
              d.status = 'UNPAID'
              AND i.status = 'CANCELLED'
          )
    )
    BEGIN
        THROW 50013,
            N'Không được tự ý thay đổi trạng thái thanh toán!',
            1;
    END;

    -- 7. Phải gỡ liên kết phụ thu trước khi hủy
    IF EXISTS
    (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.maintenance_tickets m
            ON m.charged_invoice_id = i.id
        WHERE i.status = 'CANCELLED'
    )
    BEGIN
        THROW 50014,
            N'Phải gỡ liên kết phụ thu sự cố trước khi hủy hóa đơn!',
            1;
    END;

END;
GO

-- ==========================================
-- TRIGGER 6: Ngăn xóa hợp đồng
-- Quy tắc nghiệp vụ BR12
-- ==========================================

CREATE OR ALTER TRIGGER dbo.trg_ProtectContracts
ON dbo.contracts
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM deleted)
    BEGIN
        THROW 50015,
            N'Không được xóa hợp đồng! Hãy thực hiện thanh lý hợp đồng.',
            1;
    END;
END;
GO

-- ==========================================
-- TRIGGER 7: Bảo vệ chi tiết hóa đơn
-- Quy tắc nghiệp vụ BR08, BR12
-- ==========================================

CREATE OR ALTER TRIGGER dbo.trg_ProtectInvoiceLines
ON dbo.invoice_lines
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    -- Ngăn sửa chi tiết hóa đơn
    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        THROW 50016,
            N'Không được sửa chi tiết hóa đơn đã phát hành!',
            1;
    END;

    -- Ngăn xóa chi tiết hóa đơn
    ELSE
    BEGIN
        THROW 50017,
            N'Không được xóa chi tiết hóa đơn đã phát hành!',
            1;
    END;
END;
GO

-- ==========================================
-- TRIGGER 8: Bảo vệ chỉ số điện nước đã chốt
-- Quy tắc nghiệp vụ BR12
-- ==========================================

CREATE OR ALTER TRIGGER dbo.trg_ProtectMeterReadings
ON dbo.meter_readings
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra kỳ cũ và kỳ mới sau khi cập nhật
    IF EXISTS
    (
        SELECT 1
        FROM
        (
            SELECT
                contract_id,
                billing_month,
                billing_year
            FROM deleted

            UNION

            SELECT
                contract_id,
                billing_month,
                billing_year
            FROM inserted
        ) m

        INNER JOIN dbo.invoices i
            WITH (UPDLOCK, HOLDLOCK)
            ON m.contract_id = i.contract_id
            AND m.billing_month = i.billing_month
            AND m.billing_year = i.billing_year

        WHERE i.status <> 'CANCELLED'
    )
    BEGIN
        THROW 50018,
            N'Không được sửa hoặc xóa chỉ số điện nước đã chốt hóa đơn!',
            1;
    END;
END;
GO
