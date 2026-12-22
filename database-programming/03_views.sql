SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
USE QuanLyChuoiNhaTro;
GO

-- ==========================================
-- VIEW 1: Trạng thái phòng và công nợ
-- ==========================================

CREATE OR ALTER VIEW dbo.v_RoomCurrentStatus
AS
SELECT
    b.id AS branch_id,
    b.name AS branch_name,
    r.id AS room_id,
    r.room_code,
    r.floor_no,
    r.status AS room_status,
    c.id AS contract_id,
    t.full_name AS tenant_name,
    t.phone AS tenant_phone,
    c.agreed_rent,
    c.start_date,
    c.end_date,
    ISNULL(d.total_debt, 0) AS total_debt
FROM dbo.rooms r

INNER JOIN dbo.branches b
    ON r.branch_id = b.id

LEFT JOIN dbo.contracts c
    ON r.id = c.room_id
    AND c.status = 'ACTIVE'

LEFT JOIN dbo.tenants t
    ON c.tenant_id = t.id

LEFT JOIN
(
    SELECT
        contract_id,
        SUM(total_amount - paid_amount) AS total_debt
    FROM dbo.invoices
    WHERE status <> 'CANCELLED'
    GROUP BY contract_id
) d
    ON c.id = d.contract_id;
GO

-- ==========================================
-- VIEW 2: Doanh thu theo tháng và cơ sở
-- ==========================================

CREATE OR ALTER VIEW dbo.v_MonthlyBranchRevenue
AS

WITH RevenueData AS
(
    -- Doanh thu phát sinh theo kỳ hóa đơn
    SELECT
        r.branch_id,
        i.billing_year AS revenue_year,
        i.billing_month AS revenue_month,
        i.total_amount AS billed_amount,
        CAST(0 AS DECIMAL(18,0)) AS collected_amount
    FROM dbo.invoices i

    INNER JOIN dbo.contracts c
        ON i.contract_id = c.id

    INNER JOIN dbo.rooms r
        ON c.room_id = r.id

    WHERE i.status <> 'CANCELLED'

    UNION ALL

    -- Doanh thu thực thu theo ngày thanh toán
    SELECT
        r.branch_id,
        YEAR(p.paid_at) AS revenue_year,
        MONTH(p.paid_at) AS revenue_month,
        CAST(0 AS DECIMAL(18,0)) AS billed_amount,
        p.amount AS collected_amount
    FROM dbo.payments p

    INNER JOIN dbo.invoices i
        ON p.invoice_id = i.id

    INNER JOIN dbo.contracts c
        ON i.contract_id = c.id

    INNER JOIN dbo.rooms r
        ON c.room_id = r.id

    WHERE i.status <> 'CANCELLED'
)

SELECT
    b.id AS branch_id,
    b.name AS branch_name,
    rd.revenue_year,
    rd.revenue_month,
    SUM(rd.billed_amount) AS total_billed,
    SUM(rd.collected_amount) AS total_collected
FROM RevenueData rd

INNER JOIN dbo.branches b
    ON rd.branch_id = b.id

GROUP BY
    b.id,
    b.name,
    rd.revenue_year,
    rd.revenue_month;
GO

-- ==========================================
-- VIEW 3: Danh sách hóa đơn quá hạn
-- ==========================================

CREATE OR ALTER VIEW dbo.v_OverdueInvoices
AS
SELECT
    b.id AS branch_id,
    b.name AS branch_name,
    r.room_code,
    t.full_name AS tenant_name,
    t.phone AS tenant_phone,
    c.contract_no,
    i.id AS invoice_id,
    i.invoice_no,
    i.billing_month,
    i.billing_year,
    i.total_amount,
    i.paid_amount,

    -- Tính số tiền còn nợ
    (i.total_amount - i.paid_amount)
        AS remaining_debt,

    i.due_date,

    -- Tính số ngày quá hạn
    DATEDIFF(DAY, i.due_date, GETDATE())
        AS overdue_days,

    i.status AS invoice_status

FROM dbo.invoices i

INNER JOIN dbo.contracts c
    ON i.contract_id = c.id

INNER JOIN dbo.rooms r
    ON c.room_id = r.id

INNER JOIN dbo.branches b
    ON r.branch_id = b.id

INNER JOIN dbo.tenants t
    ON c.tenant_id = t.id

WHERE i.status IN ('UNPAID', 'PARTIALLY_PAID')
    AND i.due_date < CAST(GETDATE() AS DATE)
    AND i.total_amount > i.paid_amount;
GO

-- ==========================================
-- VIEW 4: Tổng hợp quỹ tiền cọc theo cơ sở
-- ==========================================

CREATE OR ALTER VIEW dbo.v_DepositSummary
AS
SELECT
    b.id AS branch_id,
    b.name AS branch_name,

    -- Tổng số hợp đồng
    COUNT(c.id) AS total_contracts,

    -- Số hợp đồng đang hiệu lực
    SUM(
        CASE
            WHEN c.status = 'ACTIVE' THEN 1
            ELSE 0
        END
    ) AS active_contracts,

    -- Tổng tiền cọc đã nhận
    ISNULL(SUM(c.deposit_amount), 0)
        AS total_deposit_received,

    -- Tổng tiền cọc đang giữ
    SUM(
        CASE
            WHEN c.status = 'ACTIVE'
            THEN c.deposit_amount
            ELSE 0
        END
    ) AS total_deposit_held,

    -- Tổng tiền cọc đã khấu trừ
    SUM(
        CASE
            WHEN c.status = 'TERMINATED'
            THEN c.deposit_deduction
            ELSE 0
        END
    ) AS total_deposit_deducted,

    -- Tổng tiền cọc đã hoàn trả
    SUM(
        CASE
            WHEN c.status = 'TERMINATED'
            THEN c.refund_amount
            ELSE 0
        END
    ) AS total_deposit_refunded

FROM dbo.branches b

LEFT JOIN dbo.rooms r
    ON b.id = r.branch_id

LEFT JOIN dbo.contracts c
    ON r.id = c.room_id

GROUP BY
    b.id,
    b.name;
GO

-- ==========================================
-- VIEW 5: Tổng hợp thông tin khách thuê
-- ==========================================

CREATE OR ALTER VIEW dbo.v_TenantPortalSummary
AS
SELECT
    -- Thông tin khách thuê
    t.id AS tenant_id,
    t.full_name AS tenant_name,

    -- Thông tin cơ sở và phòng
    b.id AS branch_id,
    b.name AS branch_name,
    r.room_code,

    -- Thông tin hợp đồng
    c.id AS contract_id,
    c.contract_no,
    c.start_date,
    c.end_date,
    c.agreed_rent,
    c.deposit_amount,
    c.status AS contract_status,

    -- Kỳ sử dụng
    m.billing_month,
    m.billing_year,

    -- Chỉ số điện
    m.elec_old,
    m.elec_new,

    -- Lượng điện tiêu thụ
    (m.elec_new - m.elec_old
        + m.elec_replaced_usage) AS electric_usage,

    -- Chỉ số nước
    m.water_old,
    m.water_new,

    -- Lượng nước tiêu thụ
    (m.water_new - m.water_old
        + m.water_replaced_usage) AS water_usage,

    -- Thông tin hóa đơn
    i.id AS invoice_id,
    i.invoice_no,
    i.total_amount,
    i.paid_amount,

    -- Công nợ còn lại
    (i.total_amount - i.paid_amount)
        AS remaining_debt,

    i.due_date,
    i.status AS invoice_status

FROM dbo.tenants t

INNER JOIN dbo.contracts c
    ON t.id = c.tenant_id

INNER JOIN dbo.rooms r
    ON c.room_id = r.id

INNER JOIN dbo.branches b
    ON r.branch_id = b.id

LEFT JOIN dbo.meter_readings m
    ON c.id = m.contract_id

LEFT JOIN dbo.invoices i
    ON c.id = i.contract_id
    AND m.billing_month = i.billing_month
    AND m.billing_year = i.billing_year
    AND i.status <> 'CANCELLED';
GO
