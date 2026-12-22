SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
USE QuanLyChuoiNhaTro;
GO

-- Hàm tính tiền điện nước theo đơn giá có hiệu lực
CREATE OR ALTER FUNCTION dbo.fn_CalculateUtilityCost
(
    @branch_id BIGINT,
    @utility_type VARCHAR(15),
    @usage DECIMAL(10,1),
    @billing_date DATE
)
RETURNS DECIMAL(18,0)
AS
BEGIN
    DECLARE @unit_price DECIMAL(18,0);

    -- Tìm đơn giá có hiệu lực tại ngày tính tiền
    SELECT TOP 1 @unit_price = unit_price
    FROM utility_rates
    WHERE branch_id = @branch_id
      AND utility_type = @utility_type
      AND valid_from <= @billing_date
      AND (valid_to IS NULL OR valid_to > @billing_date)
    ORDER BY valid_from DESC;

    -- Không có giá hoặc lượng tiêu thụ âm
    IF @unit_price IS NULL OR @usage < 0
        RETURN NULL;

    -- Tính thành tiền
    RETURN ROUND(@usage * @unit_price, 0);
END;
GO

-- Hàm 2: Tính tỷ lệ lấp đầy phòng theo cơ sở
CREATE OR ALTER FUNCTION dbo.fn_GetRoomOccupancyRate
(
    @branch_id BIGINT
)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @total_rooms INT;
    DECLARE @occupied_rooms INT;
    DECLARE @occupancy_rate DECIMAL(5,2);

    -- Đếm tổng số phòng tại cơ sở
    SELECT @total_rooms = COUNT(*)
    FROM dbo.rooms
    WHERE branch_id = @branch_id;

    -- Đếm số phòng đang được thuê
    SELECT @occupied_rooms = COUNT(*)
    FROM dbo.rooms
    WHERE branch_id = @branch_id
      AND status = 'OCCUPIED';

    -- Tránh lỗi chia cho 0
    IF @total_rooms = 0
        RETURN 0;

    -- Tính tỷ lệ phần trăm
    SET @occupancy_rate =
        (@occupied_rooms * 100.0) / @total_rooms;

    RETURN @occupancy_rate;
END;
GO
