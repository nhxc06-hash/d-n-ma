SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
-- BƯỚC 9 | Ngô Hồng Xuân Chiến | BR01 • SQL Server 2019+
-- Cài sau 01–06. Chỉ DBA chạy. Không đổi tài khoản JDBC hay thêm login.
-- Mỗi người có một database user, một role và một SID trong qlnt.ActorMap.
USE QuanLyChuoiNhaTro;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET XACT_ABORT ON;
IF DB_NAME()<>N'QuanLyChuoiNhaTro' OR @@TRANCOUNT<>0 THROW 50900,N'Kiểm tra CSDL và giao dịch.',1;
IF SCHEMA_ID('qlnt') IS NULL EXEC(N'CREATE SCHEMA qlnt AUTHORIZATION dbo');
IF NOT EXISTS(SELECT 1 FROM sys.schemas WHERE name='qlnt' AND principal_id=USER_ID('dbo'))
    THROW 50900,N'Schema qlnt phải do dbo sở hữu.',1;
IF DATABASE_PRINCIPAL_ID('QLNT_A01_ADMIN') IS NULL CREATE ROLE QLNT_A01_ADMIN AUTHORIZATION dbo;
IF DATABASE_PRINCIPAL_ID('QLNT_A02_MANAGER') IS NULL CREATE ROLE QLNT_A02_MANAGER AUTHORIZATION dbo;
IF DATABASE_PRINCIPAL_ID('QLNT_A03_STAFF') IS NULL CREATE ROLE QLNT_A03_STAFF AUTHORIZATION dbo;
IF DATABASE_PRINCIPAL_ID('QLNT_A04_TENANT') IS NULL CREATE ROLE QLNT_A04_TENANT AUTHORIZATION dbo;
IF OBJECT_ID('qlnt.ActorMap','U') IS NULL
CREATE TABLE qlnt.ActorMap(
    user_sid varbinary(85) NOT NULL PRIMARY KEY,
    staff_id bigint NULL REFERENCES dbo.staff_users(id),
    tenant_id bigint NULL REFERENCES dbo.tenants(id),
    CONSTRAINT CK_ActorMap_one CHECK(
        (staff_id IS NOT NULL AND tenant_id IS NULL) OR
        (staff_id IS NULL AND tenant_id IS NOT NULL))
);
GO

-- Hai view nội bộ, không cấp quyền trực tiếp. Tài khoản tắt hoặc sai vai trò không có phạm vi.
CREATE OR ALTER VIEW qlnt.Actor AS
SELECT m.staff_id,m.tenant_id,COALESCE(s.role,'TENANT') AS actor_role
FROM qlnt.ActorMap m
JOIN sys.database_principals p ON p.sid=m.user_sid AND p.principal_id=USER_ID()
LEFT JOIN dbo.staff_users s ON s.id=m.staff_id
LEFT JOIN dbo.tenants t ON t.id=m.tenant_id
WHERE (s.is_active=1 AND (
    (s.role='ADMIN' AND IS_MEMBER('QLNT_A01_ADMIN')=1) OR
    (s.role='MANAGER' AND IS_MEMBER('QLNT_A02_MANAGER')=1) OR
    (s.role='STAFF' AND IS_MEMBER('QLNT_A03_STAFF')=1)))
   OR (t.is_portal_active=1 AND IS_MEMBER('QLNT_A04_TENANT')=1);
GO
CREATE OR ALTER VIEW qlnt.Scope AS
SELECT b.id AS branch_id,a.actor_role,a.staff_id
FROM qlnt.Actor a CROSS JOIN dbo.branches b
WHERE a.actor_role='ADMIN' OR (b.is_active=1 AND EXISTS(
    SELECT 1 FROM dbo.staff_branches sb WHERE sb.staff_id=a.staff_id AND sb.branch_id=b.id));
GO
CREATE OR ALTER VIEW qlnt.Branches AS
SELECT b.* FROM dbo.branches b JOIN qlnt.Scope x ON x.branch_id=b.id;
GO
CREATE OR ALTER VIEW qlnt.Staff AS
SELECT s.id,s.username,s.full_name,s.phone,s.role,s.is_active FROM dbo.staff_users s WHERE EXISTS(SELECT 1 FROM qlnt.Actor WHERE actor_role='ADMIN');
GO
CREATE OR ALTER VIEW qlnt.Assignments AS
SELECT sb.* FROM dbo.staff_branches sb WHERE EXISTS(SELECT 1 FROM qlnt.Actor WHERE actor_role='ADMIN');
GO
CREATE OR ALTER VIEW qlnt.Services AS
SELECT s.* FROM dbo.services s WHERE EXISTS(SELECT 1 FROM qlnt.Actor WHERE staff_id IS NOT NULL);
GO
CREATE OR ALTER VIEW qlnt.RoomTypes AS
SELECT t.* FROM dbo.room_types t WHERE EXISTS(SELECT 1 FROM qlnt.Actor WHERE staff_id IS NOT NULL);
GO
CREATE OR ALTER VIEW qlnt.Rooms AS
SELECT r.* FROM dbo.rooms r JOIN qlnt.Scope x ON x.branch_id=r.branch_id;
GO
CREATE OR ALTER VIEW qlnt.RoomRates AS
SELECT r.* FROM dbo.room_rates r JOIN qlnt.Scope x ON x.branch_id=r.branch_id;
GO
CREATE OR ALTER VIEW qlnt.UtilityRates AS
SELECT r.* FROM dbo.utility_rates r JOIN qlnt.Scope x ON x.branch_id=r.branch_id;
GO
CREATE OR ALTER VIEW qlnt.Contracts AS
SELECT c.* FROM dbo.contracts c JOIN dbo.rooms r ON r.id=c.room_id
WHERE EXISTS(SELECT 1 FROM qlnt.Scope x WHERE x.branch_id=r.branch_id)
   OR EXISTS(SELECT 1 FROM qlnt.Actor a WHERE a.tenant_id=c.tenant_id);
GO
CREATE OR ALTER VIEW qlnt.Members AS
SELECT m.contract_id,t.full_name,m.joined_at,m.left_at FROM dbo.contract_members m
JOIN qlnt.Contracts c ON c.id=m.contract_id JOIN dbo.tenants t ON t.id=m.tenant_id;
GO
CREATE OR ALTER VIEW qlnt.ContractServices AS
SELECT s.*,d.name FROM dbo.contract_services s JOIN qlnt.Contracts c ON c.id=s.contract_id JOIN dbo.services d ON d.id=s.service_id;
GO
CREATE OR ALTER VIEW qlnt.Tenants AS
SELECT t.id,t.citizen_id,t.full_name,t.phone,t.gender,t.dob,t.hometown,t.temp_residence_status,t.is_portal_active
FROM dbo.tenants t WHERE EXISTS(SELECT 1 FROM qlnt.Contracts c LEFT JOIN dbo.contract_members m ON m.contract_id=c.id
    WHERE t.id=c.tenant_id OR t.id=m.tenant_id);
GO
CREATE OR ALTER VIEW qlnt.MeterReadings AS
SELECT m.* FROM dbo.meter_readings m JOIN qlnt.Contracts c ON c.id=m.contract_id;
GO
CREATE OR ALTER VIEW qlnt.Invoices AS
SELECT i.* FROM dbo.invoices i JOIN qlnt.Contracts c ON c.id=i.contract_id;
GO
CREATE OR ALTER VIEW qlnt.InvoiceLines AS
SELECT l.* FROM dbo.invoice_lines l JOIN qlnt.Invoices i ON i.id=l.invoice_id;
GO
CREATE OR ALTER VIEW qlnt.Payments AS
SELECT p.id,p.invoice_id,p.receipt_no,p.amount,p.payment_method,p.paid_at FROM dbo.payments p JOIN qlnt.Invoices i ON i.id=p.invoice_id;
GO
CREATE OR ALTER VIEW qlnt.Tickets AS
SELECT t.* FROM dbo.maintenance_tickets t
WHERE EXISTS(SELECT 1 FROM qlnt.Rooms r WHERE r.id=t.room_id)
   OR EXISTS(SELECT 1 FROM qlnt.Contracts c WHERE c.id=t.contract_id);
GO
CREATE OR ALTER VIEW qlnt.MyPortal AS
SELECT v.* FROM dbo.v_TenantPortalSummary v JOIN qlnt.Actor a ON a.tenant_id=v.tenant_id;
GO
CREATE OR ALTER VIEW qlnt.Audit AS
SELECT l.* FROM dbo.audit_logs l WHERE EXISTS(SELECT 1 FROM qlnt.Actor WHERE actor_role='ADMIN');
GO
CREATE OR ALTER VIEW qlnt.RoomCurrentStatus AS
SELECT v.* FROM dbo.v_RoomCurrentStatus v JOIN qlnt.Scope x ON x.branch_id=v.branch_id WHERE x.actor_role IN ('ADMIN','MANAGER');
GO
CREATE OR ALTER VIEW qlnt.MonthlyBranchRevenue AS
SELECT v.* FROM dbo.v_MonthlyBranchRevenue v JOIN qlnt.Scope x ON x.branch_id=v.branch_id WHERE x.actor_role IN ('ADMIN','MANAGER');
GO
CREATE OR ALTER VIEW qlnt.OverdueInvoices AS
SELECT v.* FROM dbo.v_OverdueInvoices v JOIN qlnt.Scope x ON x.branch_id=v.branch_id WHERE x.actor_role IN ('ADMIN','MANAGER');
GO
CREATE OR ALTER VIEW qlnt.DepositSummary AS
SELECT v.* FROM dbo.v_DepositSummary v JOIN qlnt.Scope x ON x.branch_id=v.branch_id WHERE x.actor_role IN ('ADMIN','MANAGER');
GO

-- Bọc các thủ tục bước 6. Không nhận mã người thao tác từ client.
CREATE OR ALTER PROCEDURE qlnt.sp_CreateContract
    @contract_no varchar(100),
    @room_id bigint,
    @tenant_id bigint,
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
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('MANAGER'));
    IF @actor IS NULL THROW 50901,N'Tài khoản chưa được gắn đúng vai trò hoặc đã bị khóa.',1;
    EXEC dbo.sp_CreateContract
        @contract_no=@contract_no,
        @room_id=@room_id,
        @tenant_id=@tenant_id,
        @staff_id=@actor,
        @start_date=@start_date,
        @end_date=@end_date,
        @agreed_rent=@agreed_rent,
        @deposit_amount=@deposit_amount,
        @initial_electric=@initial_electric,
        @initial_water=@initial_water,
        @member_ids=@member_ids,
        @services=@services,
        @contract_id=@contract_id OUTPUT;
END;
GO
CREATE OR ALTER PROCEDURE qlnt.sp_TerminateContract
    @contract_id bigint,
    @return_date date,
    @deposit_deduction decimal(18,0)=0,
    @deduction_reason nvarchar(255)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('MANAGER'));
    IF @actor IS NULL THROW 50901,N'Tài khoản chưa được gắn đúng vai trò hoặc đã bị khóa.',1;
    EXEC dbo.sp_TerminateContract
        @contract_id=@contract_id,
        @staff_id=@actor,
        @return_date=@return_date,
        @deposit_deduction=@deposit_deduction,
        @deduction_reason=@deduction_reason;
END;
GO
CREATE OR ALTER PROCEDURE qlnt.sp_RecordMeterReading
    @contract_id bigint,
    @billing_year int,
    @billing_month int,
    @elec_new decimal(10,1),
    @water_new decimal(10,1),
    @note nvarchar(255)=NULL,
    @elec_replaced_usage decimal(10,1)=0,
    @water_replaced_usage decimal(10,1)=0,
    @elec_reset decimal(10,1)=NULL,
    @water_reset decimal(10,1)=NULL,
    @edit bit=0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('MANAGER','STAFF'));
    IF @actor IS NULL THROW 50901,N'Tài khoản chưa được gắn đúng vai trò hoặc đã bị khóa.',1;
    EXEC dbo.sp_RecordMeterReading
        @contract_id=@contract_id,
        @staff_id=@actor,
        @billing_year=@billing_year,
        @billing_month=@billing_month,
        @elec_new=@elec_new,
        @water_new=@water_new,
        @note=@note,
        @elec_replaced_usage=@elec_replaced_usage,
        @water_replaced_usage=@water_replaced_usage,
        @elec_reset=@elec_reset,
        @water_reset=@water_reset,
        @edit=@edit;
END;
GO
CREATE OR ALTER PROCEDURE qlnt.sp_GenerateMonthlyInvoice
    @contract_id bigint,
    @period_from date,
    @period_to date,
    @invoice_id bigint=NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('MANAGER'));
    IF @actor IS NULL THROW 50901,N'Tài khoản chưa được gắn đúng vai trò hoặc đã bị khóa.',1;
    EXEC dbo.sp_GenerateMonthlyInvoice
        @contract_id=@contract_id,
        @staff_id=@actor,
        @period_from=@period_from,
        @period_to=@period_to,
        @invoice_id=@invoice_id OUTPUT;
END;
GO
CREATE OR ALTER PROCEDURE qlnt.sp_RecordPayment
    @invoice_id bigint,
    @amount decimal(18,0),
    @payment_method varchar(20),
    @note nvarchar(255)=NULL,
    @payment_id bigint=NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('MANAGER','STAFF'));
    IF @actor IS NULL THROW 50901,N'Tài khoản chưa được gắn đúng vai trò hoặc đã bị khóa.',1;
    EXEC dbo.sp_RecordPayment
        @invoice_id=@invoice_id,
        @staff_id=@actor,
        @amount=@amount,
        @payment_method=@payment_method,
        @note=@note,
        @payment_id=@payment_id OUTPUT;
END;
GO
CREATE OR ALTER PROCEDURE qlnt.sp_CreateTenantTicket
    @contract_id bigint,
    @category nvarchar(50),
    @title nvarchar(150),
    @description nvarchar(max)=NULL,
    @ticket_id bigint=NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actor bigint=(SELECT tenant_id FROM qlnt.Actor WHERE actor_role IN ('TENANT'));
    IF @actor IS NULL THROW 50901,N'Tài khoản chưa được gắn đúng vai trò hoặc đã bị khóa.',1;
    EXEC dbo.sp_CreateTenantTicket
        @contract_id=@contract_id,
        @tenant_id=@actor,
        @category=@category,
        @title=@title,
        @description=@description,
        @ticket_id=@ticket_id OUTPUT;
END;
GO
CREATE OR ALTER PROCEDURE qlnt.sp_CancelTenantTicket
    @ticket_id bigint
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actor bigint=(SELECT tenant_id FROM qlnt.Actor WHERE actor_role IN ('TENANT'));
    IF @actor IS NULL THROW 50901,N'Tài khoản chưa được gắn đúng vai trò hoặc đã bị khóa.',1;
    EXEC dbo.sp_CancelTenantTicket
        @ticket_id=@ticket_id,
        @tenant_id=@actor;
END;
GO
CREATE OR ALTER PROCEDURE qlnt.sp_ProcessTicket
    @action varchar(12),
    @ticket_id bigint=NULL OUTPUT,
    @room_id bigint=NULL,
    @category nvarchar(50)=NULL,
    @title nvarchar(150)=NULL,
    @description nvarchar(max)=NULL,
    @repair_cost decimal(18,0)=0,
    @payer_type varchar(15)='OWNER',
    @charge_method varchar(15)=NULL,
    @handled_by bigint=NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('MANAGER','STAFF'));
    IF @actor IS NULL THROW 50901,N'Tài khoản chưa được gắn đúng vai trò hoặc đã bị khóa.',1;
    EXEC dbo.sp_ProcessTicket
        @staff_id=@actor,
        @action=@action,
        @ticket_id=@ticket_id OUTPUT,
        @room_id=@room_id,
        @category=@category,
        @title=@title,
        @description=@description,
        @repair_cost=@repair_cost,
        @payer_type=@payer_type,
        @charge_method=@charge_method,
        @handled_by=@handled_by;
END;
GO
CREATE OR ALTER PROCEDURE qlnt.sp_CancelInvoice
    @invoice_id bigint,
    @reason nvarchar(255)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('MANAGER'));
    IF @actor IS NULL THROW 50901,N'Tài khoản chưa được gắn đúng vai trò hoặc đã bị khóa.',1;
    EXEC dbo.sp_CancelInvoice
        @invoice_id=@invoice_id,
        @staff_id=@actor,
        @reason=@reason;
END;
GO

CREATE OR ALTER PROCEDURE qlnt.SaveBranch
    @code varchar(20),@name nvarchar(100),@address nvarchar(255),@phone varchar(15),@active bit=1,@id bigint=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('ADMIN'));
    IF @actor IS NULL THROW 50901,N'Không có quyền thực hiện.',1;
    BEGIN TRY
        BEGIN TRANSACTION;
        
        IF @id IS NULL
        BEGIN
            INSERT dbo.branches(code,name,address,phone,is_active) VALUES(@code,@name,@address,@phone,@active);
            SET @id=SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            UPDATE dbo.branches SET name=@name,address=@address,phone=@phone,is_active=@active WHERE id=@id AND code=@code;
            IF @@ROWCOUNT=0 THROW 50903,N'Sai mã cơ sở.',1;
        END;
        EXEC dbo.sp_WriteAuditLog @staff_id=@actor,@action='SaveBranch',@entity_name='branches',@entity_id=@id;
        COMMIT;
        SELECT @id AS id;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE qlnt.SaveStaff
    @username varchar(50),@full_name nvarchar(100),@role varchar(20),@active bit,
    @phone varchar(15)=NULL,@password_hash varchar(255)=NULL,@id bigint=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('ADMIN'));
    IF @actor IS NULL THROW 50901,N'Không có quyền thực hiện.',1;
    BEGIN TRY
        BEGIN TRANSACTION;
        
        IF @id IS NULL
        BEGIN
            IF NULLIF(TRIM(@password_hash),'') IS NULL THROW 50904,N'Cần mật khẩu đã băm.',1;
            INSERT dbo.staff_users(username,full_name,role,is_active,phone,password_hash)
            VALUES(@username,@full_name,@role,@active,@phone,@password_hash);
            SET @id=SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            UPDATE dbo.staff_users SET full_name=@full_name,role=@role,is_active=@active,phone=@phone,
                password_hash=COALESCE(NULLIF(TRIM(@password_hash),''),password_hash)
            WHERE id=@id AND username=@username;
            IF @@ROWCOUNT=0 THROW 50904,N'Sai tài khoản.',1;
        END;
        EXEC dbo.sp_WriteAuditLog @staff_id=@actor,@action='SaveStaff',@entity_name='staff_users',@entity_id=@id;
        COMMIT;
        SELECT @id AS id;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE qlnt.AssignBranch
    @staff_id bigint,@branch_id bigint,@assign bit
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('ADMIN'));
    IF @actor IS NULL THROW 50901,N'Không có quyền thực hiện.',1;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS(SELECT 1 FROM qlnt.Scope WHERE branch_id=@branch_id)
            THROW 50902,N'Ngoài cơ sở được phân công.',1;
        IF @assign=1 INSERT dbo.staff_branches(staff_id,branch_id) VALUES(@staff_id,@branch_id);
        ELSE IF @assign=0 DELETE dbo.staff_branches WHERE staff_id=@staff_id AND branch_id=@branch_id;
        ELSE THROW 50904,N'Chọn giao hoặc gỡ cơ sở.',1;
        EXEC dbo.sp_WriteAuditLog @staff_id=@actor,@action='AssignBranch',@entity_name='staff_branches',@entity_id=@staff_id,@branch_id=@branch_id;
        COMMIT;
        SELECT @staff_id AS id;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE qlnt.SaveService
    @code varchar(20),@name nvarchar(100),@unit nvarchar(30),@price decimal(18,0),
    @method varchar(20),@active bit=1,@id bigint=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('ADMIN'));
    IF @actor IS NULL THROW 50901,N'Không có quyền thực hiện.',1;
    BEGIN TRY
        BEGIN TRANSACTION;
        
        IF @id IS NULL
        BEGIN
            INSERT dbo.services(code,name,unit,default_price,calc_method,is_active)
            VALUES(@code,@name,@unit,@price,@method,@active);
            SET @id=SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            UPDATE dbo.services SET name=@name,unit=@unit,default_price=@price,calc_method=@method,is_active=@active
            WHERE id=@id AND code=@code;
            IF @@ROWCOUNT=0 THROW 50905,N'Sai dịch vụ.',1;
        END;
        EXEC dbo.sp_WriteAuditLog @staff_id=@actor,@action='SaveService',@entity_name='services',@entity_id=@id;
        COMMIT;
        SELECT @id AS id;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE qlnt.SaveRoom
    @branch_id bigint,@room_code varchar(20),@room_type_id bigint,@floor_no int,
    @status varchar(20)='AVAILABLE',@id bigint=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('MANAGER'));
    IF @actor IS NULL THROW 50901,N'Không có quyền thực hiện.',1;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS(SELECT 1 FROM qlnt.Scope WHERE branch_id=@branch_id)
            THROW 50902,N'Ngoài cơ sở được phân công.',1;
        IF @status NOT IN ('AVAILABLE','MAINTENANCE') THROW 50906,N'Chỉ hợp đồng mới được chuyển sang đang thuê.',1;
        IF @id IS NULL
        BEGIN
            INSERT dbo.rooms(branch_id,room_code,room_type_id,floor_no,status)
            VALUES(@branch_id,@room_code,@room_type_id,@floor_no,@status);
            SET @id=SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            UPDATE dbo.rooms SET room_code=@room_code,room_type_id=@room_type_id,floor_no=@floor_no,status=@status
            WHERE id=@id AND branch_id=@branch_id AND status<>'OCCUPIED';
            IF @@ROWCOUNT=0 THROW 50906,N'Không có quyền sửa phòng này hoặc phòng đang thuê.',1;
        END;
        EXEC dbo.sp_WriteAuditLog @staff_id=@actor,@action='SaveRoom',@entity_name='rooms',@entity_id=@id,@branch_id=@branch_id;
        COMMIT;
        SELECT @id AS id;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE qlnt.SetRoomRate
    @branch_id bigint,@room_type_id bigint,@price decimal(18,0),@valid_from date
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('MANAGER'));
    IF @actor IS NULL THROW 50901,N'Không có quyền thực hiện.',1;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS(SELECT 1 FROM qlnt.Scope WHERE branch_id=@branch_id)
            THROW 50902,N'Ngoài cơ sở được phân công.',1;
        DECLARE @id bigint;
        IF @valid_from<CONVERT(date,GETDATE()) THROW 50907,N'Không đổi giá hồi tố.',1;
        UPDATE dbo.room_rates WITH (UPDLOCK,HOLDLOCK) SET valid_to=@valid_from
        WHERE branch_id=@branch_id AND room_type_id=@room_type_id AND valid_to IS NULL AND valid_from<@valid_from;
        INSERT dbo.room_rates(branch_id,room_type_id,monthly_price,valid_from)
        VALUES(@branch_id,@room_type_id,@price,@valid_from);
        SET @id=SCOPE_IDENTITY();
        EXEC dbo.sp_WriteAuditLog @staff_id=@actor,@action='SetRoomRate',@entity_name='room_rates',@entity_id=@id,@branch_id=@branch_id;
        COMMIT;
        SELECT @id AS id;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE qlnt.SetUtilityRate
    @branch_id bigint,@utility_type varchar(15),@price decimal(18,0),@valid_from date
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('MANAGER'));
    IF @actor IS NULL THROW 50901,N'Không có quyền thực hiện.',1;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS(SELECT 1 FROM qlnt.Scope WHERE branch_id=@branch_id)
            THROW 50902,N'Ngoài cơ sở được phân công.',1;
        DECLARE @id bigint;
        IF @valid_from<CONVERT(date,GETDATE()) THROW 50907,N'Không đổi giá hồi tố.',1;
        UPDATE dbo.utility_rates WITH (UPDLOCK,HOLDLOCK) SET valid_to=@valid_from
        WHERE branch_id=@branch_id AND utility_type=@utility_type AND valid_to IS NULL AND valid_from<@valid_from;
        INSERT dbo.utility_rates(branch_id,utility_type,unit_price,valid_from)
        VALUES(@branch_id,@utility_type,@price,@valid_from);
        SET @id=SCOPE_IDENTITY();
        EXEC dbo.sp_WriteAuditLog @staff_id=@actor,@action='SetUtilityRate',@entity_name='utility_rates',@entity_id=@id,@branch_id=@branch_id;
        COMMIT;
        SELECT @id AS id;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE qlnt.SaveTenant
    @branch_id bigint,@citizen_id varchar(12),@full_name nvarchar(100),@phone varchar(15),
    @gender nvarchar(10)=NULL,@dob date=NULL,@hometown nvarchar(100)=NULL,
    @residence varchar(30)='PENDING',@username varchar(50)=NULL,@password_hash varchar(255)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @actor bigint=(SELECT staff_id FROM qlnt.Actor WHERE actor_role IN ('MANAGER','STAFF'));
    IF @actor IS NULL THROW 50901,N'Không có quyền thực hiện.',1;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS(SELECT 1 FROM qlnt.Scope WHERE branch_id=@branch_id)
            THROW 50902,N'Ngoài cơ sở được phân công.',1;
        DECLARE @id bigint;
        IF NULLIF(TRIM(@citizen_id),'') IS NULL OR (@username IS NULL AND @password_hash IS NOT NULL)
           OR (@username IS NOT NULL AND (NULLIF(TRIM(@username),'') IS NULL OR NULLIF(TRIM(@password_hash),'') IS NULL))
            THROW 50908,N'Kiểm tra CCCD và cặp thông tin tài khoản.',1;
        SELECT @id=id FROM dbo.tenants WITH(UPDLOCK,HOLDLOCK) WHERE citizen_id=@citizen_id;
        IF @id IS NULL
        BEGIN
            INSERT dbo.tenants(citizen_id,full_name,phone,gender,dob,hometown,temp_residence_status,username,password_hash)
            VALUES(@citizen_id,@full_name,@phone,@gender,@dob,@hometown,@residence,@username,@password_hash);
            SET @id=SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            IF EXISTS(SELECT 1 FROM dbo.contracts c WITH(HOLDLOCK) WHERE c.tenant_id=@id
                      OR EXISTS(SELECT 1 FROM dbo.contract_members m WHERE m.contract_id=c.id AND m.tenant_id=@id))
               AND NOT EXISTS(SELECT 1 FROM qlnt.Contracts c JOIN dbo.rooms r ON r.id=c.room_id
                              WHERE r.branch_id=@branch_id AND (c.tenant_id=@id OR EXISTS(
                                  SELECT 1 FROM dbo.contract_members m WHERE m.contract_id=c.id AND m.tenant_id=@id)))
                THROW 50908,N'Hồ sơ thuộc cơ sở khác.',1;
            UPDATE dbo.tenants SET full_name=@full_name,phone=@phone,gender=@gender,dob=@dob,hometown=@hometown,
                temp_residence_status=@residence,username=COALESCE(@username,username),
                password_hash=COALESCE(@password_hash,password_hash)
            WHERE id=@id;
        END;
        EXEC dbo.sp_WriteAuditLog @staff_id=@actor,@action='SaveTenant',@entity_name='tenants',@entity_id=@id,@branch_id=@branch_id;
        COMMIT;
        SELECT @id AS id;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- Chỉ cấp trên đối tượng cần thiết. Không cấp truy cập bảng gốc, ActorMap hoặc sp_WriteAuditLog.

-- 9.1 | QLNT_A01_ADMIN
GRANT SELECT ON OBJECT::qlnt.Branches TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.Staff TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.Assignments TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.Services TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.RoomTypes TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.Rooms TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.RoomRates TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.UtilityRates TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.Contracts TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.MeterReadings TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.Invoices TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.InvoiceLines TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.Payments TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.Tickets TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.Audit TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.RoomCurrentStatus TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.MonthlyBranchRevenue TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.OverdueInvoices TO QLNT_A01_ADMIN;
GRANT SELECT ON OBJECT::qlnt.DepositSummary TO QLNT_A01_ADMIN;
GRANT EXECUTE ON OBJECT::qlnt.SaveBranch TO QLNT_A01_ADMIN;
GRANT EXECUTE ON OBJECT::qlnt.SaveStaff TO QLNT_A01_ADMIN;
GRANT EXECUTE ON OBJECT::qlnt.AssignBranch TO QLNT_A01_ADMIN;
GRANT EXECUTE ON OBJECT::qlnt.SaveService TO QLNT_A01_ADMIN;
GO

-- 9.2 | QLNT_A02_MANAGER
GRANT SELECT ON OBJECT::qlnt.Branches TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.Services TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.RoomTypes TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.Rooms TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.RoomRates TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.UtilityRates TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.Contracts TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.Members TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.ContractServices TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.Tenants TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.MeterReadings TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.Invoices TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.InvoiceLines TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.Payments TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.Tickets TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.RoomCurrentStatus TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.MonthlyBranchRevenue TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.OverdueInvoices TO QLNT_A02_MANAGER;
GRANT SELECT ON OBJECT::qlnt.DepositSummary TO QLNT_A02_MANAGER;
GRANT EXECUTE ON OBJECT::qlnt.sp_CreateContract TO QLNT_A02_MANAGER;
GRANT EXECUTE ON OBJECT::qlnt.sp_TerminateContract TO QLNT_A02_MANAGER;
GRANT EXECUTE ON OBJECT::qlnt.sp_RecordMeterReading TO QLNT_A02_MANAGER;
GRANT EXECUTE ON OBJECT::qlnt.sp_GenerateMonthlyInvoice TO QLNT_A02_MANAGER;
GRANT EXECUTE ON OBJECT::qlnt.sp_RecordPayment TO QLNT_A02_MANAGER;
GRANT EXECUTE ON OBJECT::qlnt.sp_ProcessTicket TO QLNT_A02_MANAGER;
GRANT EXECUTE ON OBJECT::qlnt.sp_CancelInvoice TO QLNT_A02_MANAGER;
GRANT EXECUTE ON OBJECT::qlnt.SaveRoom TO QLNT_A02_MANAGER;
GRANT EXECUTE ON OBJECT::qlnt.SetRoomRate TO QLNT_A02_MANAGER;
GRANT EXECUTE ON OBJECT::qlnt.SetUtilityRate TO QLNT_A02_MANAGER;
GRANT EXECUTE ON OBJECT::qlnt.SaveTenant TO QLNT_A02_MANAGER;
GO

-- 9.3 | QLNT_A03_STAFF
GRANT SELECT ON OBJECT::qlnt.Branches TO QLNT_A03_STAFF;
GRANT SELECT ON OBJECT::qlnt.Services TO QLNT_A03_STAFF;
GRANT SELECT ON OBJECT::qlnt.RoomTypes TO QLNT_A03_STAFF;
GRANT SELECT ON OBJECT::qlnt.Rooms TO QLNT_A03_STAFF;
GRANT SELECT ON OBJECT::qlnt.Contracts TO QLNT_A03_STAFF;
GRANT SELECT ON OBJECT::qlnt.Members TO QLNT_A03_STAFF;
GRANT SELECT ON OBJECT::qlnt.ContractServices TO QLNT_A03_STAFF;
GRANT SELECT ON OBJECT::qlnt.Tenants TO QLNT_A03_STAFF;
GRANT SELECT ON OBJECT::qlnt.MeterReadings TO QLNT_A03_STAFF;
GRANT SELECT ON OBJECT::qlnt.Invoices TO QLNT_A03_STAFF;
GRANT SELECT ON OBJECT::qlnt.InvoiceLines TO QLNT_A03_STAFF;
GRANT SELECT ON OBJECT::qlnt.Payments TO QLNT_A03_STAFF;
GRANT SELECT ON OBJECT::qlnt.Tickets TO QLNT_A03_STAFF;
GRANT EXECUTE ON OBJECT::qlnt.sp_RecordMeterReading TO QLNT_A03_STAFF;
GRANT EXECUTE ON OBJECT::qlnt.sp_RecordPayment TO QLNT_A03_STAFF;
GRANT EXECUTE ON OBJECT::qlnt.sp_ProcessTicket TO QLNT_A03_STAFF;
GRANT EXECUTE ON OBJECT::qlnt.SaveTenant TO QLNT_A03_STAFF;
GO

-- 9.4 | QLNT_A04_TENANT
GRANT SELECT ON OBJECT::qlnt.Contracts TO QLNT_A04_TENANT;
GRANT SELECT ON OBJECT::qlnt.Members TO QLNT_A04_TENANT;
GRANT SELECT ON OBJECT::qlnt.ContractServices TO QLNT_A04_TENANT;
GRANT SELECT ON OBJECT::qlnt.MeterReadings TO QLNT_A04_TENANT;
GRANT SELECT ON OBJECT::qlnt.Invoices TO QLNT_A04_TENANT;
GRANT SELECT ON OBJECT::qlnt.InvoiceLines TO QLNT_A04_TENANT;
GRANT SELECT ON OBJECT::qlnt.Payments TO QLNT_A04_TENANT;
GRANT SELECT ON OBJECT::qlnt.Tickets TO QLNT_A04_TENANT;
GRANT SELECT ON OBJECT::qlnt.MyPortal TO QLNT_A04_TENANT;
GRANT EXECUTE ON OBJECT::qlnt.sp_CreateTenantTicket TO QLNT_A04_TENANT;
GRANT EXECUTE ON OBJECT::qlnt.sp_CancelTenantTicket TO QLNT_A04_TENANT;
GO
SELECT p.name AS vai_tro,d.permission_name AS quyen,COUNT(*) AS so_doi_tuong
FROM sys.database_permissions d JOIN sys.database_principals p ON p.principal_id=d.grantee_principal_id
WHERE p.name IN ('QLNT_A01_ADMIN','QLNT_A02_MANAGER','QLNT_A03_STAFF','QLNT_A04_TENANT') AND d.class=1 AND OBJECT_SCHEMA_NAME(d.major_id)='qlnt'
GROUP BY p.name,d.permission_name ORDER BY p.name,d.permission_name;
GO
