-- Bài 206 | T01 | Hai quản lý ký hợp đồng cùng phòng 25
-- Chạy bằng Run-Step10.ps1 -Case T01 trên bản sao mới. Không F5 trên CSDL đang học.
IF DB_NAME() NOT LIKE 'ChienT10[_]%' OR SESSION_CONTEXT(N'Test10') IS NULL
    THROW 52000,N'Hãy dùng Run-Step10.ps1 để tạo môi trường thử.',1;
INSERT dbo.staff_users(username,password_hash,full_name,role,is_active)
VALUES('ql_t01',CONVERT(varchar(64),CRYPT_GEN_RANDOM(32),2),N'Quản lý thử','MANAGER',1);
INSERT dbo.staff_branches(staff_id,branch_id) VALUES(4,1);
UPDATE dbo.tenants SET username=CONCAT('t01_',id),password_hash=CONVERT(varchar(64),CRYPT_GEN_RANDOM(32),2) WHERE id IN (48,50);
-- @A
EXEC dbo.sp_CreateContract 'T01A',25,50,2,'20261101','20271101',3500000,3500000,0,0;
-- @B 50026
EXEC dbo.sp_CreateContract 'T01B',25,48,4,'20261101','20271101',3500000,3500000,0,0;
-- @CHECK
IF (SELECT COUNT(*) FROM dbo.contracts WHERE room_id=25 AND status='ACTIVE')<>1
 OR NOT EXISTS(SELECT 1 FROM dbo.contracts WHERE contract_no='T01A' AND tenant_id=50 AND created_by=2)
 OR EXISTS(SELECT 1 FROM dbo.contracts WHERE contract_no='T01B')
 OR NOT EXISTS(SELECT 1 FROM dbo.rooms WHERE id=25 AND status='OCCUPIED')
 OR (SELECT COUNT(*) FROM dbo.audit_logs WHERE entity_name='contracts' AND [action]='CREATE')<>1
 THROW 52001,N'Sai hợp đồng hoặc trạng thái phòng.',1;
BEGIN TRY
    INSERT dbo.contracts(contract_no,room_id,tenant_id,start_date,end_date,agreed_rent,created_by)
    VALUES('T01C',25,48,'20261101','20271101',3500000,4);
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>2601 THROW;
END CATCH;

