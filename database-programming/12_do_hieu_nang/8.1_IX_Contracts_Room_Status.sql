SELECT id,room_id,status,tenant_id,contract_no
FROM dbo.contracts
WHERE room_id=1 AND status='ACTIVE'
OPTION (MAXDOP 1);
