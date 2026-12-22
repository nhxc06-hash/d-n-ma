SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
USE QuanLyChuoiNhaTro;
GO

-- ==========================================
-- PROCEDURE 1: Ghi nhật ký hoạt động
-- ==========================================

CREATE OR ALTER PROCEDURE dbo.sp_WriteAuditLog
    @action VARCHAR(50),
    @entity_name VARCHAR(50),
    @entity_id BIGINT,
    @branch_id BIGINT = NULL,
    @staff_id BIGINT = NULL,
    @tenant_id BIGINT = NULL,
    @detail NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra người thực hiện
    IF (@staff_id IS NULL AND @tenant_id IS NULL)
       OR (@staff_id IS NOT NULL AND @tenant_id IS NOT NULL)
    BEGIN
        THROW 50019,
            N'Phải xác định đúng một người thực hiện.',
            1;
    END;

    -- Kiểm tra tên hành động và tên bảng
    IF NULLIF(TRIM(@action), '') IS NULL
       OR NULLIF(TRIM(@entity_name), '') IS NULL
    BEGIN
        THROW 50020,
            N'Thiếu thao tác hoặc tên bảng.',
            1;
    END;

    -- Ghi dữ liệu vào bảng nhật ký
    INSERT INTO dbo.audit_logs
    (
        staff_id,
        tenant_id,
        branch_id,
        [action],
        entity_name,
        entity_id,
        detail
    )
    VALUES
    (
        @staff_id,
        @tenant_id,
        @branch_id,
        @action,
        @entity_name,
        @entity_id,
        @detail
    );
END;
GO
-- ==========================================================
-- 6.2 | dbo.sp_CreateContract | UC07 • Lập hợp đồng
-- @member_ids = N'[26,28]' (không gồm người đại diện)
-- @services = N'[{"service_id":1,"quantity":1}]'
-- Bỏ quantity để dùng số người ở (PER_PERSON) hoặc 1 (PER_ROOM).
-- @staff_id do Service lấy từ phiên đã đăng nhập. UC06 cấp tài khoản trước.
-- Thủ tục quản lý giao dịch. Khi lỗi, giao dịch đang mở cũng bị hoàn tác.
-- ==========================================================
CREATE OR ALTER PROCEDURE dbo.sp_CreateContract
    @contract_no varchar(100),
    @room_id bigint,
    @tenant_id bigint,
    @staff_id bigint,
    @start_date date,
    @end_date date,
    @agreed_rent decimal(18,0),
    @deposit_amount decimal(18,0),
    @initial_electric decimal(10,1),
    @initial_water decimal(10,1),
    @member_ids nvarchar(max) = N'[]',
    @services nvarchar(max) = N'[]',
    @contract_id bigint = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @contract_id = NULL;
    DECLARE @branch bigint, @type bigint, @capacity int, @state varchar(20),
            @people int, @detail nvarchar(500);
    DECLARE @members TABLE (id bigint);
    DECLARE @items TABLE (id bigint, qty int, price decimal(18,0));

    BEGIN TRY
        -- 1. Kiểm tra dữ liệu và đọc hai danh sách tùy chọn.
        SET @contract_no = TRIM(@contract_no);
        IF NULLIF(@contract_no,'') IS NULL OR DATALENGTH(@contract_no)>30
           OR @start_date IS NULL OR @start_date>CONVERT(date,GETDATE())
           OR @end_date IS NULL OR @end_date<=@start_date
           OR ISNULL(@agreed_rent,0)<=0 OR ISNULL(@deposit_amount,-1)<0
           OR ISNULL(@initial_electric,-1)<0 OR ISNULL(@initial_water,-1)<0
            THROW 50021,N'Mã hợp đồng, ngày, giá thuê, cọc hoặc chỉ số không hợp lệ.',1;

        IF ISNULL(ISJSON(@member_ids),0)<>1 OR LEFT(LTRIM(@member_ids),1)<>'['
           OR ISNULL(ISJSON(@services),0)<>1 OR LEFT(LTRIM(@services),1)<>'['
            THROW 50022,N'Người ở ghép và dịch vụ phải là hai mảng JSON.',1;
        INSERT @members SELECT TRY_CONVERT(bigint,value) FROM OPENJSON(@member_ids);
        IF EXISTS(SELECT 1 FROM @members WHERE id IS NULL OR id=@tenant_id)
           OR EXISTS(SELECT id FROM @members GROUP BY id HAVING COUNT(*)>1)
            THROW 50023,N'Người ở ghép không hợp lệ hoặc bị trùng.',1;
        SELECT @people=1+COUNT(*) FROM @members;

        IF EXISTS(SELECT 1 FROM OPENJSON(@services) WHERE type<>5)
            THROW 50024,N'Mỗi dịch vụ phải là một đối tượng JSON.',1;
        INSERT @items(id,qty)
        SELECT TRY_CONVERT(bigint,JSON_VALUE(value,'$.service_id')),
            CASE WHEN JSON_QUERY(value,'$.quantity') IS NOT NULL THEN 0
                 WHEN JSON_VALUE(value,'$.quantity') IS NOT NULL
                 THEN ISNULL(TRY_CONVERT(int,JSON_VALUE(value,'$.quantity')),0) END
        FROM OPENJSON(@services);
        IF EXISTS(SELECT 1 FROM @items WHERE id IS NULL OR qty<=0)
           OR EXISTS(SELECT id FROM @items GROUP BY id HAVING COUNT(*)>1)
            THROW 50024,N'Dịch vụ trùng hoặc số lượng không hợp lệ.',1;

        BEGIN TRANSACTION;
        -- 2. Khóa phòng trước khi kiểm tra để tránh hai người cùng thuê.
        SELECT @branch=r.branch_id,@type=r.room_type_id,@state=r.status,
               @capacity=t.max_occupants
        FROM dbo.rooms r WITH (UPDLOCK,HOLDLOCK)
        JOIN dbo.room_types t WITH (HOLDLOCK) ON t.id=r.room_type_id
        WHERE r.id=@room_id;

        IF @branch IS NULL OR NOT EXISTS(
            SELECT 1 FROM dbo.staff_users u WITH (HOLDLOCK)
            JOIN dbo.staff_branches sb WITH (HOLDLOCK) ON sb.staff_id=u.id
            JOIN dbo.branches b WITH (HOLDLOCK) ON b.id=sb.branch_id
            WHERE u.id=@staff_id AND u.role='MANAGER' AND u.is_active=1
              AND b.id=@branch AND b.is_active=1)
            THROW 50025,N'Phòng không tồn tại hoặc quản lý không có quyền tại cơ sở.',1;
        IF @state<>'AVAILABLE' OR EXISTS(
            SELECT 1 FROM dbo.contracts WITH (UPDLOCK,HOLDLOCK)
            WHERE room_id=@room_id AND status='ACTIVE')
            THROW 50026,N'Phòng không còn trống.',1;
        IF @people>@capacity
            THROW 50027,N'Số người ở vượt sức chứa của phòng.',1;
        IF (SELECT COUNT(*) FROM dbo.room_rates WITH (HOLDLOCK)
            WHERE branch_id=@branch AND room_type_id=@type
              AND valid_from<=@start_date AND (valid_to IS NULL OR valid_to>@start_date))<>1
            THROW 50028,N'Cần đúng một giá phòng hiệu lực tại ngày bắt đầu.',1;

        -- 3. Kiểm tra khách đại diện, người ở ghép và dịch vụ.
        IF NOT EXISTS(SELECT 1 FROM dbo.tenants WITH (UPDLOCK,HOLDLOCK) WHERE id=@tenant_id)
            THROW 50029,N'Chưa có hồ sơ khách đại diện.',1;
        IF EXISTS(SELECT 1 FROM dbo.contracts WITH (UPDLOCK,HOLDLOCK)
                  WHERE tenant_id=@tenant_id AND status='ACTIVE')
            THROW 50030,N'Khách đã đứng tên hợp đồng đang hiệu lực.',1;
        IF EXISTS(SELECT 1 FROM dbo.tenants WHERE id=@tenant_id
                  AND (NULLIF(TRIM(username),'') IS NULL OR NULLIF(TRIM(password_hash),'') IS NULL))
            THROW 50031,N'Cần cấp tài khoản khách thuê ở UC06 trước khi kích hoạt.',1;
        IF EXISTS(SELECT 1 FROM @members m WHERE NOT EXISTS(
                  SELECT 1 FROM dbo.tenants t WITH (HOLDLOCK) WHERE t.id=m.id))
            THROW 50023,N'Không tìm thấy hồ sơ người ở ghép.',1;
        UPDATE i SET price=s.default_price,
            qty=COALESCE(i.qty,CASE WHEN s.calc_method='PER_PERSON' THEN @people ELSE 1 END)
        FROM @items i JOIN dbo.services s WITH (HOLDLOCK) ON s.id=i.id AND s.is_active=1;
        IF EXISTS(SELECT 1 FROM @items WHERE price IS NULL)
            THROW 50024,N'Dịch vụ không tồn tại hoặc đã ngừng hoạt động.',1;
        IF EXISTS(SELECT 1 FROM dbo.contracts WITH (UPDLOCK,HOLDLOCK) WHERE contract_no=@contract_no)
            THROW 50032,N'Mã hợp đồng đã tồn tại.',1;

        -- 4. Lưu hợp đồng và các bảng con theo ID vừa tạo.
        INSERT dbo.contracts(contract_no,room_id,tenant_id,start_date,end_date,
            agreed_rent,deposit_amount,initial_electric,initial_water,created_by,status)
        VALUES(@contract_no,@room_id,@tenant_id,@start_date,@end_date,
            @agreed_rent,@deposit_amount,@initial_electric,@initial_water,@staff_id,'ACTIVE');
        SET @contract_id=CONVERT(bigint,SCOPE_IDENTITY());
        INSERT dbo.contract_members(contract_id,tenant_id,joined_at)
        SELECT @contract_id,id,@start_date FROM @members;
        INSERT dbo.contract_services(contract_id,service_id,unit_price,quantity,start_date)
        SELECT @contract_id,id,price,qty,@start_date FROM @items;
        UPDATE dbo.tenants SET is_portal_active=1 WHERE id=@tenant_id;
        UPDATE dbo.rooms SET status='OCCUPIED' WHERE id=@room_id;

        -- 5. Ghi nhật ký trong cùng giao dịch.
        SET @detail=CONCAT(N'Lập hợp đồng ',@contract_no,N', phòng ',@room_id,N', số người ',@people);
        EXEC dbo.sp_WriteAuditLog @action='CREATE',@entity_name='contracts',
             @entity_id=@contract_id,@branch_id=@branch,@staff_id=@staff_id,@detail=@detail;
        COMMIT TRANSACTION;
        SELECT @contract_id AS contract_id,@contract_no AS contract_no;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @contract_id=NULL;
        THROW;
    END CATCH;
END;
GO

-- ==========================================================
-- 6.3 | dbo.sp_TerminateContract | 
-- UC08 • Thanh lý hợp đồng, quyết toán cọc
-- ==========================================================
CREATE OR ALTER PROCEDURE dbo.sp_TerminateContract
    @contract_id bigint, @staff_id bigint, @return_date date,
    @deposit_deduction decimal(18,0)=0, @deduction_reason nvarchar(255)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @branch bigint, @detail nvarchar(500);
        DECLARE @room bigint,@start date,@deposit decimal(18,0),@fees decimal(38,0);
        SELECT @branch=r.branch_id,@room=c.room_id,@start=c.start_date,@deposit=c.deposit_amount
        FROM dbo.contracts c WITH (UPDLOCK,HOLDLOCK)
        JOIN dbo.rooms r WITH (HOLDLOCK) ON r.id=c.room_id
        WHERE c.id=@contract_id AND c.status='ACTIVE';
        IF @branch IS NULL THROW 50101,N'Hợp đồng không còn hiệu lực.',1;
        IF NOT EXISTS (
            SELECT 1 FROM dbo.staff_users u WITH (HOLDLOCK)
            JOIN dbo.staff_branches sb WITH (HOLDLOCK) ON sb.staff_id=u.id
            JOIN dbo.branches b WITH (HOLDLOCK) ON b.id=sb.branch_id
            WHERE u.id=@staff_id AND u.is_active=1 AND b.is_active=1
              AND sb.branch_id=@branch AND u.role ='MANAGER')
            THROW 50100,N'Không có quyền thao tác tại cơ sở.',1;
        IF @return_date IS NULL OR @return_date<@start OR @return_date>CONVERT(date,GETDATE())
            THROW 50102,N'Ngày trả phòng không hợp lệ.',1;
        IF EXISTS(SELECT 1 FROM dbo.invoices WITH (UPDLOCK,HOLDLOCK)
                  WHERE contract_id=@contract_id AND status<>'CANCELLED'
                  AND (status<>'PAID' OR paid_amount<>total_amount))
            THROW 50103,N'Còn hóa đơn chưa thanh toán đủ.',1;
        IF EXISTS(SELECT 1 FROM dbo.maintenance_tickets WITH (UPDLOCK,HOLDLOCK)
                  WHERE contract_id=@contract_id AND status IN ('PENDING','IN_PROGRESS'))
            THROW 50104,N'Còn sự cố đang mở.',1;
        -- Tiền nhập là TỔNG khấu trừ. Không cộng lại khoản đã lên hóa đơn.
        SELECT @fees=COALESCE(SUM(repair_cost),0)
        FROM dbo.maintenance_tickets WITH (UPDLOCK,HOLDLOCK)
        WHERE contract_id=@contract_id AND status='RESOLVED'
          AND payer_type='TENANT' AND charged_invoice_id IS NULL;
        IF @deposit_deduction IS NULL OR @deposit_deduction<@fees OR @deposit_deduction>@deposit
           OR (@deposit_deduction>0 AND NULLIF(TRIM(@deduction_reason),'') IS NULL)
            THROW 50105,N'Khấu trừ phải đủ phí chưa thu, không vượt cọc và có lý do.',1;
        UPDATE dbo.maintenance_tickets SET charge_method='DEPOSIT'
        WHERE contract_id=@contract_id AND status='RESOLVED' AND payer_type='TENANT'
          AND charged_invoice_id IS NULL AND repair_cost>0;
        UPDATE dbo.contract_members SET left_at=@return_date WHERE contract_id=@contract_id AND left_at IS NULL;
        UPDATE dbo.contract_services SET end_date=@return_date WHERE contract_id=@contract_id AND end_date IS NULL;
        UPDATE dbo.contracts SET status='TERMINATED',terminated_at=SYSDATETIME(),
            deposit_deduction=@deposit_deduction,deduction_reason=@deduction_reason WHERE id=@contract_id;
        UPDATE dbo.rooms SET status='AVAILABLE' WHERE id=@room;
        SET @detail=CONCAT(N'Trả phòng ',CONVERT(char(10),@return_date,23),N', trừ ',@deposit_deduction,
                           N', hoàn ',@deposit-@deposit_deduction,N'. ',@deduction_reason);
        EXEC dbo.sp_WriteAuditLog @action='TERMINATE',@entity_name='contracts',
            @entity_id=@contract_id,@branch_id=@branch,@staff_id=@staff_id,@detail=@detail;
        COMMIT TRANSACTION;
        SELECT @contract_id AS contract_id,@deposit-@deposit_deduction AS refund_amount;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ==========================================================
-- 6.4 | dbo.sp_RecordMeterReading | UC09 • Ghi mới hoặc sửa kỳ gần nhất chưa chốt
-- ==========================================================
CREATE OR ALTER PROCEDURE dbo.sp_RecordMeterReading
    @contract_id bigint, @staff_id bigint, @billing_year int, @billing_month int,
    @elec_new decimal(10,1), @water_new decimal(10,1), @note nvarchar(255)=NULL,
    @elec_replaced_usage decimal(10,1)=0, @water_replaced_usage decimal(10,1)=0,
    @elec_reset decimal(10,1)=NULL, @water_reset decimal(10,1)=NULL, @edit bit=0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @branch bigint, @detail nvarchar(500);
        DECLARE @start date,@e decimal(10,1),@w decimal(10,1),@id bigint,
                @action varchar(15),@period date;
        SELECT @branch=r.branch_id,@start=c.start_date,@e=c.initial_electric,@w=c.initial_water
        FROM dbo.contracts c WITH (UPDLOCK,HOLDLOCK)
        JOIN dbo.rooms r WITH (HOLDLOCK) ON r.id=c.room_id
        WHERE c.id=@contract_id AND c.status='ACTIVE';
        IF @branch IS NULL THROW 50101,N'Hợp đồng không còn hiệu lực.',1;
        IF NOT EXISTS (
            SELECT 1 FROM dbo.staff_users u WITH (HOLDLOCK)
            JOIN dbo.staff_branches sb WITH (HOLDLOCK) ON sb.staff_id=u.id
            JOIN dbo.branches b WITH (HOLDLOCK) ON b.id=sb.branch_id
            WHERE u.id=@staff_id AND u.is_active=1 AND b.is_active=1
              AND sb.branch_id=@branch AND u.role IN ('MANAGER','STAFF'))
            THROW 50100,N'Không có quyền thao tác tại cơ sở.',1;
        IF ISNULL(@billing_year,0) NOT BETWEEN 2020 AND 9999 OR ISNULL(@billing_month,0) NOT BETWEEN 1 AND 12
            THROW 50110,N'Kỳ điện nước không hợp lệ.',1;
        SET @period=DATEFROMPARTS(@billing_year,@billing_month,1);
        IF EOMONTH(@period)<@start OR EXISTS(SELECT 1 FROM dbo.meter_readings WITH (UPDLOCK,HOLDLOCK)
            WHERE contract_id=@contract_id AND (billing_year>@billing_year OR
                  (billing_year=@billing_year AND billing_month>@billing_month)))
            THROW 50111,N'Chỉ ghi theo thứ tự thời gian hoặc sửa kỳ mới nhất.',1;
        SELECT @id=id FROM dbo.meter_readings WITH (UPDLOCK,HOLDLOCK)
        WHERE contract_id=@contract_id AND billing_year=@billing_year AND billing_month=@billing_month;
        IF @edit IS NULL OR (@id IS NULL AND @edit=1) OR (@id IS NOT NULL AND @edit=0)
            THROW 50112,N'Kỳ đã có chỉ số hoặc không tìm thấy kỳ cần sửa.',1;
        IF EXISTS(SELECT 1 FROM dbo.invoices WITH (HOLDLOCK) WHERE contract_id=@contract_id
                  AND billing_year=@billing_year AND billing_month=@billing_month AND status<>'CANCELLED')
            THROW 50113,N'Đã có hóa đơn còn hiệu lực.',1;
        -- Nếu không có kỳ trước, giữ nguyên chỉ số ban đầu trên hợp đồng.
        SELECT TOP (1) @e=elec_new,@w=water_new FROM dbo.meter_readings
        WHERE contract_id=@contract_id AND (@id IS NULL OR id<>@id)
        ORDER BY billing_year DESC,billing_month DESC;
        IF (@elec_reset IS NOT NULL OR @water_reset IS NOT NULL OR @elec_replaced_usage>0 OR @water_replaced_usage>0)
           AND (NULLIF(TRIM(@note),'') IS NULL OR (@elec_replaced_usage>0 AND @elec_reset IS NULL)
                OR (@water_replaced_usage>0 AND @water_reset IS NULL))
            THROW 50114,N'Thay đồng hồ cần chỉ số đầu mới và ghi chú.',1;
        SELECT @e=COALESCE(@elec_reset,@e),@w=COALESCE(@water_reset,@w);
        IF @e<0 OR @w<0 OR ISNULL(@elec_new,-1)<@e OR ISNULL(@water_new,-1)<@w
           OR ISNULL(@elec_replaced_usage,-1)<0 OR ISNULL(@water_replaced_usage,-1)<0
            THROW 50115,N'Chỉ số âm hoặc nhỏ hơn chỉ số đầu kỳ.',1;
        IF @edit=0
        BEGIN
            INSERT dbo.meter_readings(contract_id,billing_year,billing_month,elec_old,elec_new,water_old,water_new,
                elec_replaced_usage,water_replaced_usage,note,recorded_by)
            VALUES(@contract_id,@billing_year,@billing_month,@e,@elec_new,@w,@water_new,
                @elec_replaced_usage,@water_replaced_usage,@note,@staff_id);
            SELECT @id=SCOPE_IDENTITY(),@action='CREATE';
        END
        ELSE
        BEGIN
            UPDATE dbo.meter_readings SET elec_old=@e,elec_new=@elec_new,water_old=@w,water_new=@water_new,
                elec_replaced_usage=@elec_replaced_usage,water_replaced_usage=@water_replaced_usage,
                note=@note,recorded_by=@staff_id,recorded_at=SYSDATETIME() WHERE id=@id;
            SET @action='UPDATE';
        END;
        SET @detail=CONCAT(N'Kỳ ',@billing_month,'/',@billing_year,N', hợp đồng ',@contract_id,N'. ',@note);
        EXEC dbo.sp_WriteAuditLog @action=@action,@entity_name='meter_readings',
            @entity_id=@id,@branch_id=@branch,@staff_id=@staff_id,@detail=@detail;
        COMMIT TRANSACTION;
        SELECT @id AS reading_id,@elec_new-@e+@elec_replaced_usage AS electric_usage,
               @water_new-@w+@water_replaced_usage AS water_usage;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ==========================================================
-- 6.5 | dbo.sp_GenerateMonthlyInvoice | UC10 • Chốt hóa đơn. Hai ngày đều được tính tiền.
-- ==========================================================
CREATE OR ALTER PROCEDURE dbo.sp_GenerateMonthlyInvoice
    @contract_id bigint, @staff_id bigint, @period_from date, @period_to date,
    @invoice_id bigint=NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @branch bigint, @detail nvarchar(500);
        DECLARE @start date,@rent decimal(18,0),@e decimal(12,1),@w decimal(12,1),
                @ep decimal(18,0),@wp decimal(18,0),@total decimal(18,0),@issued datetime2(0)=SYSDATETIME(),
                @y int=YEAR(@period_from),@m int=MONTH(@period_from),
                @no varchar(30)=CONCAT('HD',LEFT(REPLACE(CONVERT(varchar(36),NEWID()),'-',''),28));
        DECLARE @lines TABLE(n int IDENTITY PRIMARY KEY,kind varchar(20),descr nvarchar(255),
            qty decimal(10,2),price decimal(18,0),ticket bigint NULL);
        SELECT @branch=r.branch_id,@start=c.start_date,@rent=c.agreed_rent
        FROM dbo.contracts c WITH (UPDLOCK,HOLDLOCK)
        JOIN dbo.rooms r WITH (HOLDLOCK) ON r.id=c.room_id
        WHERE c.id=@contract_id AND c.status='ACTIVE';
        IF @branch IS NULL THROW 50101,N'Hợp đồng không còn hiệu lực.',1;
        IF NOT EXISTS (
            SELECT 1 FROM dbo.staff_users u WITH (HOLDLOCK)
            JOIN dbo.staff_branches sb WITH (HOLDLOCK) ON sb.staff_id=u.id
            JOIN dbo.branches b WITH (HOLDLOCK) ON b.id=sb.branch_id
            WHERE u.id=@staff_id AND u.is_active=1 AND b.is_active=1
              AND sb.branch_id=@branch AND u.role ='MANAGER')
            THROW 50100,N'Không có quyền thao tác tại cơ sở.',1;
        IF @period_from IS NULL OR @period_to IS NULL OR @period_from<@start OR @period_to<@period_from
           OR @period_to>EOMONTH(@period_from)
            THROW 50120,N'Kỳ tính tiền phải trong một tháng và không trước ngày nhận phòng.',1;
        IF EXISTS(SELECT 1 FROM dbo.invoices WITH (UPDLOCK,HOLDLOCK) WHERE contract_id=@contract_id
                  AND billing_year=@y AND billing_month=@m AND status<>'CANCELLED')
            THROW 50121,N'Đã chốt hóa đơn kỳ này.',1;
        SELECT @e=elec_new-elec_old+elec_replaced_usage,@w=water_new-water_old+water_replaced_usage
        FROM dbo.meter_readings WITH (UPDLOCK,HOLDLOCK)
        WHERE contract_id=@contract_id AND billing_year=@y AND billing_month=@m;
        IF @e IS NULL THROW 50122,N'Chưa ghi chỉ số điện nước.',1;
        SELECT @ep=MAX(CASE WHEN utility_type='ELECTRIC' THEN unit_price END),
               @wp=MAX(CASE WHEN utility_type='WATER' THEN unit_price END)
        FROM dbo.utility_rates WITH (HOLDLOCK)
        WHERE branch_id=@branch AND valid_from<=@period_from AND (valid_to IS NULL OR valid_to>@period_to)
        HAVING COUNT(*)=2;
        IF @ep IS NULL OR @wp IS NULL THROW 50123,N'Thiếu hoặc trùng đơn giá điện nước.',1;
        
        -- Làm tròn tiền tháng lẻ trước khi lưu, không lưu tỷ lệ ngày vào quantity.
        INSERT @lines(kind,descr,qty,price) VALUES
        ('RENT',N'Tiền phòng',1,ROUND(@rent*(DATEDIFF(day,@period_from,@period_to)+1)/DAY(EOMONTH(@period_from)),0)),
        ('ELECTRIC',N'Điện',@e,@ep),('WATER',N'Nước',@w,@wp);
        INSERT @lines(kind,descr,qty,price)
        SELECT 'SERVICE',s.name,cs.quantity,cs.unit_price
        FROM dbo.contract_services cs WITH (HOLDLOCK) JOIN dbo.services s ON s.id=cs.service_id
        WHERE cs.contract_id=@contract_id AND cs.start_date<=@period_to AND (cs.end_date IS NULL OR cs.end_date>=@period_from);
        INSERT @lines(kind,descr,qty,price,ticket)
        SELECT 'REPAIR',CONCAT(N'Sự cố ',ticket_no,N' - ',title),1,repair_cost,id
        FROM dbo.maintenance_tickets WITH (UPDLOCK,HOLDLOCK)
        WHERE contract_id=@contract_id AND status='RESOLVED' AND payer_type='TENANT'
          AND charge_method='INVOICE' AND charged_invoice_id IS NULL AND repair_cost>0;
        
        -- Trigger 5.5 bảo vệ tổng tiền nên phải tính xong trước khi INSERT.
        SELECT @total=SUM(ROUND(qty*price,0)) FROM @lines;
        INSERT dbo.invoices(invoice_no,contract_id,billing_year,billing_month,period_from,period_to,
            total_amount,issued_at,due_date)
        VALUES(@no,@contract_id,@y,@m,@period_from,@period_to,@total,@issued,DATEADD(day,5,CONVERT(date,@issued)));
        SET @invoice_id=SCOPE_IDENTITY();
        INSERT dbo.invoice_lines(invoice_id,line_no,line_type,description,quantity,unit_price)
        SELECT @invoice_id,n,kind,descr,qty,price FROM @lines;
        UPDATE t SET charged_invoice_id=@invoice_id
        FROM dbo.maintenance_tickets t JOIN @lines l ON l.ticket=t.id;
        SET @detail=CONCAT(N'Chốt ',@no,N', kỳ ',@m,'/',@y,N', tổng ',@total);
        EXEC dbo.sp_WriteAuditLog @action='CREATE',@entity_name='invoices',
            @entity_id=@invoice_id,@branch_id=@branch,@staff_id=@staff_id,@detail=@detail;
        COMMIT TRANSACTION;
        SELECT @invoice_id AS invoice_id,@no AS invoice_no,@total AS total_amount;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ==========================================================
-- 6.6 | dbo.sp_RecordPayment | UC11 • Thu một phần hoặc toàn bộ dư nợ
-- ==========================================================
CREATE OR ALTER PROCEDURE dbo.sp_RecordPayment
    @invoice_id bigint, @staff_id bigint, @amount decimal(18,0), @payment_method varchar(20),
    @note nvarchar(255)=NULL, @payment_id bigint=NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @branch bigint, @detail nvarchar(500);
        DECLARE @contract_id bigint,@due decimal(18,0),@state varchar(20),
                @receipt varchar(30)=CONCAT('PT',LEFT(REPLACE(CONVERT(varchar(36),NEWID()),'-',''),28));
        SELECT @contract_id=contract_id FROM dbo.invoices WHERE id=@invoice_id;
        SELECT @branch=r.branch_id FROM dbo.contracts c WITH (UPDLOCK,HOLDLOCK)
        JOIN dbo.rooms r ON r.id=c.room_id WHERE c.id=@contract_id;
        IF @branch IS NULL THROW 50130,N'Không tìm thấy hóa đơn.',1;
        IF NOT EXISTS (
            SELECT 1 FROM dbo.staff_users u WITH (HOLDLOCK)
            JOIN dbo.staff_branches sb WITH (HOLDLOCK) ON sb.staff_id=u.id
            JOIN dbo.branches b WITH (HOLDLOCK) ON b.id=sb.branch_id
            WHERE u.id=@staff_id AND u.is_active=1 AND b.is_active=1
              AND sb.branch_id=@branch AND u.role IN ('MANAGER','STAFF'))
            THROW 50100,N'Không có quyền thao tác tại cơ sở.',1;
        SELECT @due=total_amount-paid_amount,@state=status FROM dbo.invoices WITH (UPDLOCK,HOLDLOCK)
        WHERE id=@invoice_id AND contract_id=@contract_id;
        IF @state IS NULL OR @state NOT IN ('UNPAID','PARTIALLY_PAID')
            THROW 50131,N'Hóa đơn đã thu đủ hoặc đã hủy.',1;
        IF ISNULL(@amount,0)<=0 OR @amount>@due THROW 50132,N'Tiền thu phải dương và không vượt dư nợ.',1;
        IF ISNULL(@payment_method,'') NOT IN ('CASH','TRANSFER') THROW 50133,N'Sai hình thức thu.',1;
        INSERT dbo.payments(receipt_no,invoice_id,amount,payment_method,received_by,note)
        VALUES(@receipt,@invoice_id,@amount,@payment_method,@staff_id,@note);
        SET @payment_id=SCOPE_IDENTITY();
        -- Chỉ trigger 5.3 cập nhật tiền đã trả và trạng thái.
        SET @due=@due-@amount;
        SET @state=CASE WHEN @due=0 THEN 'PAID' ELSE 'PARTIALLY_PAID' END;
        IF NOT EXISTS(SELECT 1 FROM dbo.invoices WHERE id=@invoice_id AND status=@state AND total_amount-paid_amount=@due)
            THROW 50134,N'Kiểm tra trigger đồng bộ thanh toán 5.3.',1;
        SET @detail=CONCAT(@receipt,N', hóa đơn ',@invoice_id,N', thu ',@amount);
        EXEC dbo.sp_WriteAuditLog @action='CREATE',@entity_name='payments',
            @entity_id=@payment_id,@branch_id=@branch,@staff_id=@staff_id,@detail=@detail;
        COMMIT TRANSACTION;
        SELECT @payment_id AS payment_id,@receipt AS receipt_no,@due AS remaining_debt,@state AS invoice_status;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ==========================================================
-- 6.7 | dbo.sp_CreateTenantTicket | UC13 • Khách đại diện báo sự cố
-- ==========================================================
CREATE OR ALTER PROCEDURE dbo.sp_CreateTenantTicket
    @contract_id bigint, @tenant_id bigint, @category nvarchar(50), @title nvarchar(150),
    @description nvarchar(max)=NULL, @ticket_id bigint=NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @branch bigint, @detail nvarchar(500);
        DECLARE @room_id bigint,@owner bigint,@no varchar(30);
        SELECT @branch=r.branch_id,@owner=c.tenant_id,@room_id=c.room_id
        FROM dbo.contracts c WITH (UPDLOCK,HOLDLOCK)
        JOIN dbo.rooms r WITH (HOLDLOCK) ON r.id=c.room_id
        WHERE c.id=@contract_id AND c.status='ACTIVE';
        IF @branch IS NULL THROW 50101,N'Hợp đồng không còn hiệu lực.',1;
        IF @owner<>@tenant_id OR NOT EXISTS(SELECT 1 FROM dbo.tenants WITH (HOLDLOCK)
            WHERE id=@tenant_id AND is_portal_active=1)
            THROW 50140,N'Không có quyền trên hợp đồng này.',1;
        IF NULLIF(TRIM(@category),'') IS NULL OR NULLIF(TRIM(@title),'') IS NULL
            THROW 50141,N'Cần nhập loại và tiêu đề sự cố.',1;
        SET @no=CONCAT('SC',LEFT(REPLACE(CONVERT(varchar(36),NEWID()),'-',''),28));
        INSERT dbo.maintenance_tickets(ticket_no,room_id,contract_id,reported_by_type,category,title,description)
        VALUES(@no,@room_id,@contract_id,'TENANT',@category,@title,@description);
        SET @ticket_id=SCOPE_IDENTITY();
        SET @detail=CONCAT(@no,N' - ',@title);
        EXEC dbo.sp_WriteAuditLog @action='CREATE',@entity_name='maintenance_tickets',
            @entity_id=@ticket_id,@branch_id=@branch,@tenant_id=@tenant_id,@detail=@detail;
        COMMIT TRANSACTION;
        SELECT @ticket_id AS ticket_id,@no AS ticket_no,'PENDING' AS status;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ==========================================================
-- 6.8 | dbo.sp_CancelTenantTicket | UC13 • Khách hủy phiếu do mình gửi
-- ==========================================================
CREATE OR ALTER PROCEDURE dbo.sp_CancelTenantTicket
    @ticket_id bigint, @tenant_id bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @branch bigint, @detail nvarchar(500);
        DECLARE @contract_id bigint,@owner bigint;
        SELECT @contract_id=contract_id FROM dbo.maintenance_tickets WHERE id=@ticket_id AND reported_by_type='TENANT';
        SELECT @branch=r.branch_id,@owner=c.tenant_id
        FROM dbo.contracts c WITH (UPDLOCK,HOLDLOCK)
        JOIN dbo.rooms r WITH (HOLDLOCK) ON r.id=c.room_id
        WHERE c.id=@contract_id AND c.status='ACTIVE';
        IF @branch IS NULL THROW 50101,N'Hợp đồng không còn hiệu lực.',1;
        IF @owner<>@tenant_id OR NOT EXISTS(SELECT 1 FROM dbo.tenants WITH (HOLDLOCK)
            WHERE id=@tenant_id AND is_portal_active=1)
            THROW 50140,N'Không có quyền trên hợp đồng này.',1;
        UPDATE dbo.maintenance_tickets SET status='CANCELLED'
        WHERE id=@ticket_id AND contract_id=@contract_id AND status='PENDING' AND reported_by_type='TENANT';
        IF @@ROWCOUNT=0 THROW 50142,N'Chỉ được hủy phiếu đang chờ tiếp nhận.',1;
        SET @detail=N'Khách hủy phiếu đang chờ';
        EXEC dbo.sp_WriteAuditLog @action='CANCEL',@entity_name='maintenance_tickets',
            @entity_id=@ticket_id,@branch_id=@branch,@tenant_id=@tenant_id,@detail=@detail;
        COMMIT TRANSACTION;
        SELECT @ticket_id AS ticket_id,'CANCELLED' AS status;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ==========================================================
-- 6.9 | dbo.sp_ProcessTicket | UC14 • CREATE → ACCEPT → RESOLVE
-- ==========================================================
CREATE OR ALTER PROCEDURE dbo.sp_ProcessTicket
    @staff_id bigint, @action varchar(12), @ticket_id bigint=NULL OUTPUT,
    @room_id bigint=NULL, @category nvarchar(50)=NULL, @title nvarchar(150)=NULL,
    @description nvarchar(max)=NULL, @repair_cost decimal(18,0)=0,
    @payer_type varchar(15)='OWNER', @charge_method varchar(15)=NULL, @handled_by bigint=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @branch bigint, @detail nvarchar(500);
        DECLARE @contract_id bigint,@no varchar(30),@state varchar(20);
        IF ISNULL(@action,'') NOT IN ('CREATE','ACCEPT','RESOLVE')
            THROW 50150,N'Chọn CREATE, ACCEPT hoặc RESOLVE.',1;
        IF @action<>'CREATE'
        BEGIN
            SET @room_id=NULL;
            SELECT @room_id=room_id,@contract_id=contract_id FROM dbo.maintenance_tickets WHERE id=@ticket_id;
        END;
        IF @action='CREATE'
        BEGIN
            SELECT @branch=branch_id FROM dbo.rooms WITH (UPDLOCK,HOLDLOCK) WHERE id=@room_id;
            SELECT @contract_id=id FROM dbo.contracts WITH (UPDLOCK,HOLDLOCK) WHERE room_id=@room_id AND status='ACTIVE';
        END
        ELSE IF @contract_id IS NOT NULL
        BEGIN
            SELECT @branch=r.branch_id
            FROM dbo.contracts c WITH (UPDLOCK,HOLDLOCK)
            JOIN dbo.rooms r WITH (HOLDLOCK) ON r.id=c.room_id
            WHERE c.id=@contract_id AND c.status='ACTIVE';
            IF @branch IS NULL THROW 50101,N'Hợp đồng không còn hiệu lực.',1;
        END
        ELSE SELECT @branch=branch_id FROM dbo.rooms WITH (HOLDLOCK) WHERE id=@room_id;
        IF NOT EXISTS (
            SELECT 1 FROM dbo.staff_users u WITH (HOLDLOCK)
            JOIN dbo.staff_branches sb WITH (HOLDLOCK) ON sb.staff_id=u.id
            JOIN dbo.branches b WITH (HOLDLOCK) ON b.id=sb.branch_id
            WHERE u.id=@staff_id AND u.is_active=1 AND b.is_active=1
              AND sb.branch_id=@branch AND u.role IN ('MANAGER','STAFF'))
            THROW 50100,N'Không có quyền thao tác tại cơ sở.',1;
        IF @action='CREATE'
        BEGIN
            IF NULLIF(TRIM(@category),'') IS NULL OR NULLIF(TRIM(@title),'') IS NULL
                THROW 50141,N'Cần nhập loại và tiêu đề sự cố.',1;
            SET @no=CONCAT('SC',LEFT(REPLACE(CONVERT(varchar(36),NEWID()),'-',''),28));
            INSERT dbo.maintenance_tickets(ticket_no,room_id,contract_id,reported_by_type,category,title,description)
            VALUES(@no,@room_id,@contract_id,'STAFF',@category,@title,@description);
            SET @ticket_id=SCOPE_IDENTITY();
            SET @state='PENDING';
        END
        ELSE IF @action='ACCEPT'
        BEGIN
            SET @handled_by=COALESCE(@handled_by,@staff_id);
            IF NOT EXISTS(SELECT 1 FROM dbo.staff_users u JOIN dbo.staff_branches sb ON sb.staff_id=u.id
                          WHERE u.id=@handled_by AND sb.branch_id=@branch AND u.is_active=1 AND u.role IN ('STAFF','MANAGER'))
                THROW 50151,N'Người xử lý không thuộc cơ sở.',1;
            SET @state='IN_PROGRESS';
            UPDATE dbo.maintenance_tickets SET status=@state,handled_by=@handled_by
            WHERE id=@ticket_id AND status='PENDING';
            IF @@ROWCOUNT=0 THROW 50152,N'Phiếu không còn chờ tiếp nhận.',1;
        END
        ELSE
        BEGIN
            IF ISNULL(@repair_cost,-1)<0 OR ISNULL(@payer_type,'') NOT IN ('OWNER','TENANT')
                THROW 50153,N'Chi phí hoặc bên chịu phí không hợp lệ.',1;
            IF (@payer_type='TENANT' AND (@contract_id IS NULL OR
                (@repair_cost>0 AND ISNULL(@charge_method,'') NOT IN ('INVOICE','DEPOSIT'))))
                OR ((@payer_type='OWNER' OR @repair_cost=0) AND @charge_method IS NOT NULL)
                THROW 50154,N'Kiểm tra hợp đồng và cách thu phí sửa chữa.',1;
            SET @state='RESOLVED';
            UPDATE dbo.maintenance_tickets SET status=@state,resolved_at=SYSDATETIME(),
                repair_cost=@repair_cost,payer_type=@payer_type,charge_method=@charge_method
            WHERE id=@ticket_id AND status='IN_PROGRESS';
            IF @@ROWCOUNT=0 THROW 50155,N'Chỉ hoàn tất phiếu đang xử lý.',1;
        END;
        SET @detail=CONCAT(N'Phiếu ',@ticket_id,N' chuyển sang ',@state);
        EXEC dbo.sp_WriteAuditLog @action=@action,@entity_name='maintenance_tickets',
            @entity_id=@ticket_id,@branch_id=@branch,@staff_id=@staff_id,@detail=@detail;
        COMMIT TRANSACTION;
        SELECT @ticket_id AS ticket_id,@state AS status;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ==========================================================
-- 6.10 | dbo.sp_CancelInvoice | UC10 • Hủy hóa đơn chưa thu và gỡ phụ thu
-- ==========================================================
CREATE OR ALTER PROCEDURE dbo.sp_CancelInvoice
    @invoice_id bigint, @staff_id bigint, @reason nvarchar(255)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @branch bigint, @detail nvarchar(500);
        DECLARE @contract_id bigint;
        SELECT @contract_id=contract_id FROM dbo.invoices WHERE id=@invoice_id;
        SELECT @branch=r.branch_id FROM dbo.contracts c WITH (UPDLOCK,HOLDLOCK)
        JOIN dbo.rooms r ON r.id=c.room_id WHERE c.id=@contract_id;
        IF @branch IS NULL THROW 50130,N'Không tìm thấy hóa đơn.',1;
        IF NOT EXISTS (
            SELECT 1 FROM dbo.staff_users u WITH (HOLDLOCK)
            JOIN dbo.staff_branches sb WITH (HOLDLOCK) ON sb.staff_id=u.id
            JOIN dbo.branches b WITH (HOLDLOCK) ON b.id=sb.branch_id
            WHERE u.id=@staff_id AND u.is_active=1 AND b.is_active=1
              AND sb.branch_id=@branch AND u.role ='MANAGER')
            THROW 50100,N'Không có quyền thao tác tại cơ sở.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.invoices WITH (UPDLOCK,HOLDLOCK)
                      WHERE id=@invoice_id AND status='UNPAID' AND paid_amount=0)
           OR EXISTS(SELECT 1 FROM dbo.payments WITH (HOLDLOCK) WHERE invoice_id=@invoice_id)
            THROW 50160,N'Chỉ được hủy hóa đơn chưa thu tiền.',1;
        UPDATE dbo.maintenance_tickets SET charged_invoice_id=NULL WHERE charged_invoice_id=@invoice_id;
        UPDATE dbo.invoices SET status='CANCELLED' WHERE id=@invoice_id;
        SET @detail=CONCAT(N'Hủy hóa đơn ',@invoice_id,N'. ',@reason);
        EXEC dbo.sp_WriteAuditLog @action='CANCEL',@entity_name='invoices',
            @entity_id=@invoice_id,@branch_id=@branch,@staff_id=@staff_id,@detail=@detail;
        COMMIT TRANSACTION;
        SELECT @invoice_id AS invoice_id,'CANCELLED' AS status;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
