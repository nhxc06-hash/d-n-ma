-- Bổ sung Default, Khóa ngoại (FK) và Ràng buộc CHECK toàn vẹn dữ liệu
-- Phụ trách: Trọng Diệp (75DCHT21232)

USE [QuanLyChuoiNhaTro];
GO

-- DEFAULTS
ALTER TABLE [dbo].[audit_logs] ADD DEFAULT (sysdatetime()) FOR [created_at];
ALTER TABLE [dbo].[branches] ADD DEFAULT ((1)) FOR [is_active];
ALTER TABLE [dbo].[contract_services] ADD DEFAULT ((1)) FOR [quantity];
ALTER TABLE [dbo].[contracts] ADD DEFAULT ((0)) FOR [initial_electric];
ALTER TABLE [dbo].[contracts] ADD DEFAULT ((0)) FOR [initial_water];
ALTER TABLE [dbo].[contracts] ADD DEFAULT ((0)) FOR [deposit_amount];
ALTER TABLE [dbo].[contracts] ADD DEFAULT ((0)) FOR [deposit_deduction];
ALTER TABLE [dbo].[contracts] ADD DEFAULT ('ACTIVE') FOR [status];
ALTER TABLE [dbo].[invoices] ADD DEFAULT ((0)) FOR [total_amount];
ALTER TABLE [dbo].[invoices] ADD DEFAULT ((0)) FOR [paid_amount];
ALTER TABLE [dbo].[invoices] ADD DEFAULT ('UNPAID') FOR [status];
ALTER TABLE [dbo].[invoices] ADD DEFAULT (sysdatetime()) FOR [issued_at];
ALTER TABLE [dbo].[maintenance_tickets] ADD DEFAULT ((0)) FOR [repair_cost];
ALTER TABLE [dbo].[maintenance_tickets] ADD DEFAULT ('OWNER') FOR [payer_type];
ALTER TABLE [dbo].[maintenance_tickets] ADD DEFAULT ('PENDING') FOR [status];
ALTER TABLE [dbo].[maintenance_tickets] ADD DEFAULT (sysdatetime()) FOR [reported_at];
ALTER TABLE [dbo].[meter_readings] ADD DEFAULT ((0)) FOR [elec_replaced_usage];
ALTER TABLE [dbo].[meter_readings] ADD DEFAULT ((0)) FOR [water_replaced_usage];
ALTER TABLE [dbo].[meter_readings] ADD DEFAULT (sysdatetime()) FOR [recorded_at];
ALTER TABLE [dbo].[payments] ADD DEFAULT (sysdatetime()) FOR [paid_at];
ALTER TABLE [dbo].[rooms] ADD DEFAULT ('AVAILABLE') FOR [status];
ALTER TABLE [dbo].[services] ADD DEFAULT ((1)) FOR [is_active];
ALTER TABLE [dbo].[staff_branches] ADD DEFAULT (sysdatetime()) FOR [assigned_at];
ALTER TABLE [dbo].[staff_users] ADD DEFAULT ((1)) FOR [is_active];
ALTER TABLE [dbo].[tenants] ADD DEFAULT ('PENDING') FOR [temp_residence_status];
ALTER TABLE [dbo].[tenants] ADD DEFAULT ((0)) FOR [is_portal_active];
GO

-- FOREIGN KEYS
ALTER TABLE [dbo].[audit_logs] WITH CHECK ADD CONSTRAINT [FK_al_branch] FOREIGN KEY([branch_id]) REFERENCES [dbo].[branches] ([id]);
ALTER TABLE [dbo].[audit_logs] WITH CHECK ADD CONSTRAINT [FK_al_staff] FOREIGN KEY([staff_id]) REFERENCES [dbo].[staff_users] ([id]);
ALTER TABLE [dbo].[audit_logs] WITH CHECK ADD CONSTRAINT [FK_al_tenant] FOREIGN KEY([tenant_id]) REFERENCES [dbo].[tenants] ([id]);

ALTER TABLE [dbo].[contract_members] WITH CHECK ADD CONSTRAINT [FK_cm_contract] FOREIGN KEY([contract_id]) REFERENCES [dbo].[contracts] ([id]);
ALTER TABLE [dbo].[contract_members] WITH CHECK ADD CONSTRAINT [FK_cm_tenant] FOREIGN KEY([tenant_id]) REFERENCES [dbo].[tenants] ([id]);

ALTER TABLE [dbo].[contract_services] WITH CHECK ADD CONSTRAINT [FK_cs_contract] FOREIGN KEY([contract_id]) REFERENCES [dbo].[contracts] ([id]);
ALTER TABLE [dbo].[contract_services] WITH CHECK ADD CONSTRAINT [FK_cs_service] FOREIGN KEY([service_id]) REFERENCES [dbo].[services] ([id]);

ALTER TABLE [dbo].[contracts] WITH CHECK ADD CONSTRAINT [FK_contracts_room] FOREIGN KEY([room_id]) REFERENCES [dbo].[rooms] ([id]);
ALTER TABLE [dbo].[contracts] WITH CHECK ADD CONSTRAINT [FK_contracts_staff] FOREIGN KEY([created_by]) REFERENCES [dbo].[staff_users] ([id]);
ALTER TABLE [dbo].[contracts] WITH CHECK ADD CONSTRAINT [FK_contracts_tenant] FOREIGN KEY([tenant_id]) REFERENCES [dbo].[tenants] ([id]);

ALTER TABLE [dbo].[invoice_lines] WITH CHECK ADD CONSTRAINT [FK_il_invoice] FOREIGN KEY([invoice_id]) REFERENCES [dbo].[invoices] ([id]);
ALTER TABLE [dbo].[invoices] WITH CHECK ADD CONSTRAINT [FK_invoices_contract] FOREIGN KEY([contract_id]) REFERENCES [dbo].[contracts] ([id]);

ALTER TABLE [dbo].[maintenance_tickets] WITH CHECK ADD CONSTRAINT [FK_mt_contract_room] FOREIGN KEY([contract_id], [room_id]) REFERENCES [dbo].[contracts] ([id], [room_id]);
ALTER TABLE [dbo].[maintenance_tickets] WITH CHECK ADD CONSTRAINT [FK_mt_invoice] FOREIGN KEY([charged_invoice_id]) REFERENCES [dbo].[invoices] ([id]);
ALTER TABLE [dbo].[maintenance_tickets] WITH CHECK ADD CONSTRAINT [FK_mt_room] FOREIGN KEY([room_id]) REFERENCES [dbo].[rooms] ([id]);
ALTER TABLE [dbo].[maintenance_tickets] WITH CHECK ADD CONSTRAINT [FK_mt_staff] FOREIGN KEY([handled_by]) REFERENCES [dbo].[staff_users] ([id]);
ALTER TABLE [dbo].[maintenance_tickets] WITH CHECK ADD CONSTRAINT [FK_ticket_invoice_contract] FOREIGN KEY([charged_invoice_id], [contract_id]) REFERENCES [dbo].[invoices] ([id], [contract_id]);

ALTER TABLE [dbo].[meter_readings] WITH CHECK ADD CONSTRAINT [FK_mr_contract] FOREIGN KEY([contract_id]) REFERENCES [dbo].[contracts] ([id]);
ALTER TABLE [dbo].[meter_readings] WITH CHECK ADD CONSTRAINT [FK_mr_staff] FOREIGN KEY([recorded_by]) REFERENCES [dbo].[staff_users] ([id]);

ALTER TABLE [dbo].[payments] WITH CHECK ADD CONSTRAINT [FK_payments_invoice] FOREIGN KEY([invoice_id]) REFERENCES [dbo].[invoices] ([id]);
ALTER TABLE [dbo].[payments] WITH CHECK ADD CONSTRAINT [FK_payments_staff] FOREIGN KEY([received_by]) REFERENCES [dbo].[staff_users] ([id]);

ALTER TABLE [dbo].[room_rates] WITH CHECK ADD CONSTRAINT [FK_room_rates_branch] FOREIGN KEY([branch_id]) REFERENCES [dbo].[branches] ([id]);
ALTER TABLE [dbo].[room_rates] WITH CHECK ADD CONSTRAINT [FK_room_rates_type] FOREIGN KEY([room_type_id]) REFERENCES [dbo].[room_types] ([id]);

ALTER TABLE [dbo].[rooms] WITH CHECK ADD CONSTRAINT [FK_rooms_branch] FOREIGN KEY([branch_id]) REFERENCES [dbo].[branches] ([id]);
ALTER TABLE [dbo].[rooms] WITH CHECK ADD CONSTRAINT [FK_rooms_type] FOREIGN KEY([room_type_id]) REFERENCES [dbo].[room_types] ([id]);

ALTER TABLE [dbo].[staff_branches] WITH CHECK ADD CONSTRAINT [FK_sb_branch] FOREIGN KEY([branch_id]) REFERENCES [dbo].[branches] ([id]);
ALTER TABLE [dbo].[staff_branches] WITH CHECK ADD CONSTRAINT [FK_sb_staff] FOREIGN KEY([staff_id]) REFERENCES [dbo].[staff_users] ([id]);

ALTER TABLE [dbo].[utility_rates] WITH CHECK ADD CONSTRAINT [FK_utility_rates_branch] FOREIGN KEY([branch_id]) REFERENCES [dbo].[branches] ([id]);
GO

-- CHECK CONSTRAINTS
ALTER TABLE [dbo].[audit_logs] WITH CHECK ADD CONSTRAINT [CK_al_actor] CHECK (([staff_id] IS NOT NULL AND [tenant_id] IS NULL) OR ([staff_id] IS NULL AND [tenant_id] IS NOT NULL));
ALTER TABLE [dbo].[contract_members] WITH CHECK ADD CONSTRAINT [CK_fix_contract_members] CHECK (([left_at] IS NULL OR [left_at]>=[joined_at]));
ALTER TABLE [dbo].[contract_services] WITH CHECK ADD CONSTRAINT [CK_fix_contract_services] CHECK (([quantity]>(0) AND [unit_price]>=(0) AND ([end_date] IS NULL OR [end_date]>=[start_date])));
ALTER TABLE [dbo].[contracts] WITH CHECK ADD CONSTRAINT [CK_contracts_dates_money] CHECK (([end_date]>[start_date] AND [deposit_amount]>=(0) AND [deposit_deduction]>=(0) AND [deposit_deduction]<=[deposit_amount] AND [agreed_rent]>(0) AND ([status]='TERMINATED' OR [status]='ACTIVE')));
ALTER TABLE [dbo].[contracts] WITH CHECK ADD CONSTRAINT [CK_fix_contracts] CHECK (([initial_electric]>=(0) AND [initial_water]>=(0)));
ALTER TABLE [dbo].[invoice_lines] WITH CHECK ADD CONSTRAINT [CK_fix_invoice_lines] CHECK (([line_no]>(0) AND [quantity]>=(0) AND [unit_price]>=(0) AND ([quantity]>(0) OR ([line_type]='WATER' OR [line_type]='ELECTRICITY' OR [line_type]='ELECTRIC'))));
ALTER TABLE [dbo].[invoices] WITH CHECK ADD CONSTRAINT [CK_fix_invoices] CHECK (([billing_year]>=(2020) AND [billing_year]<=(9999) AND ([billing_month]>=(1) AND [billing_month]<=(12)) AND [period_from]<=[period_to] AND datepart(year,[period_from])=[billing_year] AND datepart(month,[period_from])=[billing_month] AND datepart(year,[period_to])=[billing_year] AND datepart(month,[period_to])=[billing_month]));
ALTER TABLE [dbo].[invoices] WITH CHECK ADD CONSTRAINT [CK_invoices_paid] CHECK (([paid_amount]>=(0) AND [paid_amount]<=[total_amount]));
ALTER TABLE [dbo].[invoices] WITH CHECK ADD CONSTRAINT [CK_invoices_status] CHECK (([status]='CANCELLED' OR [status]='PAID' OR [status]='PARTIALLY_PAID' OR [status]='UNPAID'));
ALTER TABLE [dbo].[maintenance_tickets] WITH CHECK ADD CONSTRAINT [CK_fix_maintenance_tickets] CHECK ((([reported_by_type]<>'TENANT' OR [contract_id] IS NOT NULL) AND ([charged_invoice_id] IS NULL OR [contract_id] IS NOT NULL AND [payer_type]='TENANT' AND [charge_method] IS NOT NULL AND [charge_method]='INVOICE')));
ALTER TABLE [dbo].[maintenance_tickets] WITH CHECK ADD CONSTRAINT [CK_mt_rules] CHECK ((([reported_by_type]='TENANT' OR [reported_by_type]='STAFF') AND ([payer_type]='TENANT' OR [payer_type]='OWNER') AND ([charge_method] IS NULL OR ([charge_method]='DEPOSIT' OR [charge_method]='INVOICE')) AND ([status]='CANCELLED' OR [status]='RESOLVED' OR [status]='IN_PROGRESS' OR [status]='PENDING') AND [repair_cost]>=(0)));
ALTER TABLE [dbo].[meter_readings] WITH CHECK ADD CONSTRAINT [CK_mr_values] CHECK (([billing_month]>=(1) AND [billing_month]<=(12) AND [billing_year]>=(2020) AND [elec_old]>=(0) AND [elec_new]>=[elec_old] AND [water_old]>=(0) AND [water_new]>=[water_old] AND [elec_replaced_usage]>=(0) AND [water_replaced_usage]>=(0)));
ALTER TABLE [dbo].[payments] WITH CHECK ADD CONSTRAINT [CK_payments_amount] CHECK (([amount]>(0)));
ALTER TABLE [dbo].[payments] WITH CHECK ADD CONSTRAINT [CK_payments_method] CHECK (([payment_method]='TRANSFER' OR [payment_method]='CASH'));
ALTER TABLE [dbo].[room_rates] WITH CHECK ADD CONSTRAINT [CK_rr_valid] CHECK (([monthly_price]>(0) AND ([valid_to] IS NULL OR [valid_to]>[valid_from])));
ALTER TABLE [dbo].[room_types] WITH CHECK ADD CONSTRAINT [CK_fix_room_types] CHECK (([area_m2]>(0) AND [max_occupants]>(0)));
ALTER TABLE [dbo].[rooms] WITH CHECK ADD CONSTRAINT [CK_rooms_status] CHECK (([status]='MAINTENANCE' OR [status]='OCCUPIED' OR [status]='AVAILABLE'));
ALTER TABLE [dbo].[services] WITH CHECK ADD CONSTRAINT [CK_services_method] CHECK ((([calc_method]='PER_PERSON' OR [calc_method]='PER_ROOM') AND [default_price]>=(0)));
ALTER TABLE [dbo].[staff_users] WITH CHECK ADD CONSTRAINT [CK_staff_role] CHECK (([role]='STAFF' OR [role]='MANAGER' OR [role]='ADMIN'));
ALTER TABLE [dbo].[utility_rates] WITH CHECK ADD CONSTRAINT [CK_fix_utility_rates] CHECK ((datepart(day,[valid_from])=(1)));
ALTER TABLE [dbo].[utility_rates] WITH CHECK ADD CONSTRAINT [CK_ur_valid] CHECK (([unit_price]>=(0) AND ([utility_type]='WATER' OR [utility_type]='ELECTRIC') AND ([valid_to] IS NULL OR [valid_to]>[valid_from])));
GO
