SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
-- Chỉ dùng trên CSDL thử nghiệm mới, trước khi cài trigger.
DECLARE @mode varchar(10)='DEMO'; -- DEMO / STANDARD / STRESS
DECLARE @b int,@r int,@t int,@c int,@m int;
SELECT @b=b,@r=r,@t=t,@c=c,@m=m FROM (VALUES
 ('DEMO',3,30,50,24,5),('STANDARD',5,500,1000,450,24),('STRESS',10,2500,5000,2250,24)
) v(mode,b,r,t,c,m) WHERE mode=@mode;
IF @b IS NULL THROW 51000,N'Sai chế độ',1;
IF OBJECT_ID('dbo.FK_ticket_invoice_contract','F') IS NULL THROW 51001,N'Chạy 02 trước',1;
IF EXISTS(SELECT 1 FROM sys.identity_columns WHERE OBJECT_SCHEMA_NAME(object_id)='dbo' AND last_value IS NOT NULL)
 OR EXISTS(SELECT 1 FROM dbo.staff_branches) OR EXISTS(SELECT 1 FROM dbo.invoice_lines)
 THROW 51002,N'Cần CSDL mới, chưa sinh ID. Không ghi đè dữ liệu.',1;
DECLARE @start date=DATEADD(month,1-@m,CONVERT(date,'20261101'));
BEGIN TRY
BEGIN TRAN;
CREATE TABLE #nums(n int PRIMARY KEY);
WITH d(n) AS (SELECT * FROM (VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) x(n))
INSERT #nums SELECT TOP (@t) ROW_NUMBER() OVER(ORDER BY a.n,b.n,c.n,e.n) AS seq FROM d a CROSS JOIN d b CROSS JOIN d c CROSS JOIN d e ORDER BY seq;
INSERT dbo.branches(code,name,address,phone)
 SELECT CONCAT('CS',n),CASE n WHEN 1 THEN N'Cầu Giấy' WHEN 2 THEN N'Hà Đông' ELSE CONCAT(N'Cơ sở ',n) END,CONCAT(n,N' phố Mẫu, Hà Nội'),'0000000000' FROM #nums WHERE n<=@b ORDER BY n;
INSERT dbo.room_types(code,name,area_m2,max_occupants) VALUES('STD',N'Phòng tiêu chuẩn',25,3);
INSERT dbo.rooms(branch_id,room_type_id,room_code,floor_no,status)
 SELECT (n-1)%@b+1,1,CONCAT('P',200+n),2,CASE WHEN n<=@c THEN 'OCCUPIED' WHEN n=@r THEN 'MAINTENANCE' ELSE 'AVAILABLE' END FROM #nums WHERE n<=@r ORDER BY n;
INSERT dbo.staff_users(username,password_hash,full_name,role,is_active)
 SELECT CONCAT('mau',n),CONVERT(varchar(64),CRYPT_GEN_RANDOM(32),2),CONCAT(N'Nhân viên mẫu ',n),CASE n WHEN 1 THEN 'ADMIN' WHEN 2 THEN 'MANAGER' ELSE 'STAFF' END,0 FROM #nums WHERE n<=3 ORDER BY n;
INSERT dbo.staff_branches(staff_id,branch_id,assigned_at) VALUES(2,1,@start),(3,1,@start);
INSERT dbo.tenants(citizen_id,full_name,phone,hometown)
 SELECT RIGHT('000000000000'+CAST(n AS varchar(12)),12),CONCAT(N'Nguyễn Văn Mẫu ',n),'0000000000',N'Hà Nội' FROM #nums ORDER BY n;
INSERT dbo.room_rates(branch_id,room_type_id,monthly_price,valid_from,valid_to)
 SELECT id,1,3300000,DATEADD(year,-1,@start),@start FROM dbo.branches UNION ALL SELECT id,1,3500000,@start,NULL FROM dbo.branches;
INSERT dbo.utility_rates(branch_id,utility_type,unit_price,valid_from,valid_to)
 SELECT id,kind,price,@start,NULL FROM dbo.branches CROSS JOIN (VALUES('ELECTRIC',3800),('WATER',25000)) v(kind,price)
 UNION ALL SELECT id,kind,price,DATEADD(year,-1,@start),@start FROM dbo.branches CROSS JOIN (VALUES('ELECTRIC',3600),('WATER',23000)) v(kind,price);
INSERT dbo.services(code,name,unit,default_price,calc_method) VALUES('DV',N'Internet, rác và gửi xe',N'gói',250000,'PER_ROOM');
INSERT dbo.contracts(contract_no,room_id,tenant_id,start_date,end_date,agreed_rent,deposit_amount,created_by)
 SELECT CONCAT('HD',n),n,n,@start,'20271231',3500000,3500000,1 FROM #nums src WHERE n<=@c ORDER BY src.n;
INSERT dbo.contract_members(contract_id,tenant_id,joined_at) SELECT id,id+@c,@start FROM dbo.contracts WHERE id%2=1;
INSERT dbo.contract_services(contract_id,service_id,unit_price,start_date) SELECT id,1,250000,@start FROM dbo.contracts;
SELECT c.id cid,nums.n-1 k,DATEADD(month,nums.n-1,@start) dt,120+(c.id-1)%41 el,8+(c.id-1)%9 wa INTO #ky FROM dbo.contracts c CROSS JOIN #nums nums WHERE nums.n<=@m;
CREATE UNIQUE CLUSTERED INDEX ix_ky ON #ky(cid,dt);
INSERT dbo.meter_readings(contract_id,billing_year,billing_month,elec_old,elec_new,water_old,water_new,recorded_by,recorded_at)
 SELECT cid,YEAR(dt),MONTH(dt),k*el,(k+1)*el,k*wa,(k+1)*wa,1,EOMONTH(dt) FROM #ky;
INSERT dbo.invoices(invoice_no,contract_id,billing_year,billing_month,period_from,period_to,issued_at,due_date,total_amount)
 SELECT CONCAT('INV',cid,'-',k),cid,YEAR(dt),MONTH(dt),dt,EOMONTH(dt),EOMONTH(dt),DATEADD(day,5,EOMONTH(dt)),3750000+el*3800+wa*25000 FROM #ky;
INSERT dbo.invoice_lines(invoice_id,line_no,line_type,description,quantity,unit_price)
 SELECT i.id,v.num,v.kind,v.des,v.qty,v.price FROM dbo.invoices i JOIN #ky x ON i.contract_id=x.cid AND i.period_from=x.dt
 CROSS APPLY (VALUES(1,'RENT',N'Tiền phòng',1,3500000),(2,'ELECTRIC',N'Điện',el,3800),(3,'WATER',N'Nước',wa,25000),(4,'SERVICE',N'Gói dịch vụ',1,250000)) v(num,kind,des,qty,price);
INSERT dbo.payments(receipt_no,invoice_id,amount,payment_method,paid_at,received_by)
 SELECT CONCAT('PT',id),id,CASE WHEN period_from='20261101' THEN 3000000 ELSE total_amount END,'TRANSFER',issued_at,1 FROM dbo.invoices WHERE period_from<'20261101' OR contract_id%3<>0
 UNION ALL SELECT CONCAT('DOT2-',id),id,total_amount-3000000,'CASH',DATEADD(day,3,issued_at),1 FROM dbo.invoices WHERE period_from='20261101' AND contract_id%3=1;
UPDATE i SET paid_amount=p.a,status=CASE WHEN p.a=i.total_amount THEN 'PAID' ELSE 'PARTIALLY_PAID' END FROM dbo.invoices i JOIN (SELECT invoice_id,SUM(amount) a FROM dbo.payments GROUP BY invoice_id)p ON p.invoice_id=i.id OPTION (HASH JOIN);
INSERT dbo.maintenance_tickets(ticket_no,room_id,contract_id,reported_by_type,category,title,reported_at)
 VALUES('SC01',1,1,'TENANT',N'Điện',N'Đèn không sáng','20261201');
INSERT dbo.maintenance_tickets(ticket_no,room_id,reported_by_type,category,title,reported_at,resolved_at,status,repair_cost,handled_by)
 VALUES('SC02',@r,'STAFF',N'Nước',N'Thay vòi nước','20261201','20261202','RESOLVED',150000,1);
INSERT dbo.audit_logs(tenant_id,branch_id,action,entity_name,entity_id,detail,created_at) VALUES(1,1,'CREATE','maintenance_tickets',1,N'Gửi yêu cầu sửa đèn','20261201');
IF (SELECT COUNT(*) FROM dbo.invoices)<>@c*@m OR (SELECT COUNT(*) FROM dbo.invoice_lines)<>4*@c*@m THROW 51003,N'Sai số dòng',1;
DECLARE @bad int;
SELECT @bad=COUNT(*) FROM dbo.invoices i LEFT JOIN (SELECT invoice_id,SUM(line_amount) a FROM dbo.invoice_lines GROUP BY invoice_id) l ON l.invoice_id=i.id LEFT JOIN (SELECT invoice_id,SUM(amount) a FROM dbo.payments GROUP BY invoice_id) p ON p.invoice_id=i.id WHERE ISNULL(l.a,-1)<>i.total_amount OR ISNULL(p.a,0)<>i.paid_amount OPTION (HASH JOIN);
IF @bad>0 THROW 51004,N'Lệch tổng tiền',1;
DROP TABLE #ky,#nums;
COMMIT;
SELECT @mode AS mode,COUNT(*) AS invoices,SUM(total_amount) AS billed,SUM(paid_amount) AS paid FROM dbo.invoices;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK;
 THROW;
END CATCH;
GO




