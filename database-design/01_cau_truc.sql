-- Tạo database và toàn bộ 18 bảng nghiệp vụ, khóa chính (PK), Unique Index
-- Phụ trách: Trọng Diệp (75DCHT21232)

IF DB_ID(N'QuanLyChuoiNhaTro') IS NULL
    CREATE DATABASE [QuanLyChuoiNhaTro];
GO

USE [QuanLyChuoiNhaTro];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE TABLE [dbo].[audit_logs](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[staff_id] [bigint] NULL,
	[tenant_id] [bigint] NULL,
	[branch_id] [bigint] NULL,
	[action] [varchar](50) NOT NULL,
	[entity_name] [varchar](50) NOT NULL,
	[entity_id] [bigint] NULL,
	[detail] [nvarchar](max) NULL,
	[created_at] [datetime2](0) NOT NULL
);
GO

CREATE TABLE [dbo].[branches](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[code] [varchar](20) NOT NULL UNIQUE,
	[name] [nvarchar](100) NOT NULL,
	[address] [nvarchar](255) NOT NULL,
	[phone] [varchar](15) NOT NULL,
	[is_active] [bit] NOT NULL
);
GO

CREATE TABLE [dbo].[room_types](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[code] [varchar](20) NOT NULL UNIQUE,
	[name] [nvarchar](100) NOT NULL,
	[area_m2] [decimal](6, 2) NOT NULL,
	[max_occupants] [int] NOT NULL,
	[description] [nvarchar](255) NULL
);
GO

CREATE TABLE [dbo].[rooms](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[branch_id] [bigint] NOT NULL,
	[room_type_id] [bigint] NOT NULL,
	[room_code] [varchar](20) NOT NULL,
	[floor_no] [int] NOT NULL,
	[status] [varchar](20) NOT NULL,
	CONSTRAINT [UQ_rooms_branch_code] UNIQUE NONCLUSTERED ([branch_id], [room_code])
);
GO

CREATE TABLE [dbo].[room_rates](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[branch_id] [bigint] NOT NULL,
	[room_type_id] [bigint] NOT NULL,
	[monthly_price] [decimal](18, 0) NOT NULL,
	[valid_from] [date] NOT NULL,
	[valid_to] [date] NULL
);
GO

CREATE TABLE [dbo].[services](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[code] [varchar](20) NOT NULL UNIQUE,
	[name] [nvarchar](100) NOT NULL,
	[unit] [nvarchar](30) NOT NULL,
	[default_price] [decimal](18, 0) NOT NULL,
	[calc_method] [varchar](20) NOT NULL,
	[is_active] [bit] NOT NULL
);
GO

CREATE TABLE [dbo].[staff_users](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[username] [varchar](50) NOT NULL UNIQUE,
	[password_hash] [varchar](255) NOT NULL,
	[full_name] [nvarchar](100) NOT NULL,
	[phone] [varchar](15) NULL,
	[role] [varchar](20) NOT NULL,
	[is_active] [bit] NOT NULL
);
GO

CREATE TABLE [dbo].[staff_branches](
	[staff_id] [bigint] NOT NULL,
	[branch_id] [bigint] NOT NULL,
	[assigned_at] [datetime2](0) NOT NULL,
	CONSTRAINT [PK_staff_branches] PRIMARY KEY CLUSTERED ([staff_id], [branch_id])
);
GO

CREATE TABLE [dbo].[tenants](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[citizen_id] [varchar](12) NOT NULL UNIQUE,
	[username] [varchar](50) NULL,
	[password_hash] [varchar](255) NULL,
	[full_name] [nvarchar](100) NOT NULL,
	[phone] [varchar](15) NOT NULL,
	[gender] [nvarchar](10) NULL,
	[dob] [date] NULL,
	[hometown] [nvarchar](100) NULL,
	[temp_residence_status] [varchar](30) NOT NULL,
	[is_portal_active] [bit] NOT NULL
);
GO

CREATE TABLE [dbo].[contracts](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[contract_no] [varchar](30) NOT NULL UNIQUE,
	[room_id] [bigint] NOT NULL,
	[tenant_id] [bigint] NOT NULL,
	[start_date] [date] NOT NULL,
	[end_date] [date] NOT NULL,
	[agreed_rent] [decimal](18, 0) NOT NULL,
	[initial_electric] [decimal](10, 1) NOT NULL,
	[initial_water] [decimal](10, 1) NOT NULL,
	[deposit_amount] [decimal](18, 0) NOT NULL,
	[deposit_deduction] [decimal](18, 0) NOT NULL,
	[deduction_reason] [nvarchar](255) NULL,
	[refund_amount] AS (case when [status]='TERMINATED' then [deposit_amount]-[deposit_deduction] end),
	[terminated_at] [datetime2](0) NULL,
	[status] [varchar](20) NOT NULL,
	[created_by] [bigint] NOT NULL,
	CONSTRAINT [UQ_contracts_id_room] UNIQUE NONCLUSTERED ([id], [room_id])
);
GO

CREATE TABLE [dbo].[contract_members](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[contract_id] [bigint] NOT NULL,
	[tenant_id] [bigint] NOT NULL,
	[joined_at] [date] NOT NULL,
	[left_at] [date] NULL,
	CONSTRAINT [UQ_cm_contract_tenant_joined] UNIQUE NONCLUSTERED ([contract_id], [tenant_id], [joined_at])
);
GO

CREATE TABLE [dbo].[contract_services](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[contract_id] [bigint] NOT NULL,
	[service_id] [bigint] NOT NULL,
	[unit_price] [decimal](18, 0) NOT NULL,
	[quantity] [int] NOT NULL,
	[start_date] [date] NOT NULL,
	[end_date] [date] NULL
);
GO

CREATE TABLE [dbo].[meter_readings](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[contract_id] [bigint] NOT NULL,
	[billing_month] [int] NOT NULL,
	[billing_year] [int] NOT NULL,
	[elec_old] [decimal](10, 1) NOT NULL,
	[elec_new] [decimal](10, 1) NOT NULL,
	[water_old] [decimal](10, 1) NOT NULL,
	[water_new] [decimal](10, 1) NOT NULL,
	[elec_replaced_usage] [decimal](10, 1) NOT NULL,
	[water_replaced_usage] [decimal](10, 1) NOT NULL,
	[note] [nvarchar](255) NULL,
	[recorded_at] [datetime2](0) NOT NULL,
	[recorded_by] [bigint] NOT NULL,
	CONSTRAINT [UQ_mr_contract_period] UNIQUE NONCLUSTERED ([contract_id], [billing_year], [billing_month])
);
GO

CREATE TABLE [dbo].[invoices](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[invoice_no] [varchar](30) NOT NULL UNIQUE,
	[contract_id] [bigint] NOT NULL,
	[billing_year] [int] NOT NULL,
	[billing_month] [int] NOT NULL,
	[period_from] [date] NOT NULL,
	[period_to] [date] NOT NULL,
	[total_amount] [decimal](18, 0) NOT NULL,
	[paid_amount] [decimal](18, 0) NOT NULL,
	[status] [varchar](20) NOT NULL,
	[issued_at] [datetime2](0) NOT NULL,
	[due_date] [date] NOT NULL,
	CONSTRAINT [UQ_invoice_contract] UNIQUE NONCLUSTERED ([id], [contract_id])
);
GO

CREATE TABLE [dbo].[invoice_lines](
	[invoice_id] [bigint] NOT NULL,
	[line_no] [int] NOT NULL,
	[line_type] [varchar](20) NOT NULL,
	[description] [nvarchar](255) NOT NULL,
	[quantity] [decimal](10, 2) NOT NULL,
	[unit_price] [decimal](18, 0) NOT NULL,
	[line_amount] AS (CONVERT([decimal](18,0),round([quantity]*[unit_price],(0)))) PERSISTED,
	CONSTRAINT [PK_invoice_lines] PRIMARY KEY CLUSTERED ([invoice_id], [line_no])
);
GO

CREATE TABLE [dbo].[payments](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[receipt_no] [varchar](30) NOT NULL UNIQUE,
	[invoice_id] [bigint] NOT NULL,
	[amount] [decimal](18, 0) NOT NULL,
	[payment_method] [varchar](20) NOT NULL,
	[paid_at] [datetime2](0) NOT NULL,
	[received_by] [bigint] NOT NULL,
	[note] [nvarchar](255) NULL
);
GO

CREATE TABLE [dbo].[maintenance_tickets](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[ticket_no] [varchar](30) NOT NULL UNIQUE,
	[room_id] [bigint] NOT NULL,
	[contract_id] [bigint] NULL,
	[reported_by_type] [varchar](15) NOT NULL,
	[handled_by] [bigint] NULL,
	[category] [nvarchar](50) NOT NULL,
	[title] [nvarchar](150) NOT NULL,
	[description] [nvarchar](max) NULL,
	[repair_cost] [decimal](18, 0) NOT NULL,
	[payer_type] [varchar](15) NOT NULL,
	[charge_method] [varchar](15) NULL,
	[charged_invoice_id] [bigint] NULL,
	[status] [varchar](20) NOT NULL,
	[reported_at] [datetime2](0) NOT NULL,
	[resolved_at] [datetime2](0) NULL
);
GO

CREATE TABLE [dbo].[utility_rates](
	[id] [bigint] IDENTITY(1,1) NOT NULL PRIMARY KEY CLUSTERED,
	[branch_id] [bigint] NOT NULL,
	[utility_type] [varchar](15) NOT NULL,
	[unit_price] [decimal](18, 0) NOT NULL,
	[valid_from] [date] NOT NULL,
	[valid_to] [date] NULL
);
GO

-- Filtered Unique Indexes
CREATE UNIQUE NONCLUSTERED INDEX [UX_contracts_room_active] ON [dbo].[contracts]([room_id]) WHERE ([status]='ACTIVE');
GO
CREATE UNIQUE NONCLUSTERED INDEX [UX_contracts_tenant_active] ON [dbo].[contracts]([tenant_id]) WHERE ([status]='ACTIVE');
GO
CREATE UNIQUE NONCLUSTERED INDEX [UX_invoices_contract_period_active] ON [dbo].[invoices]([contract_id], [billing_year], [billing_month]) WHERE ([status]<>'CANCELLED');
GO
CREATE UNIQUE NONCLUSTERED INDEX [UX_tenants_username] ON [dbo].[tenants]([username]) WHERE ([username] IS NOT NULL);
GO
