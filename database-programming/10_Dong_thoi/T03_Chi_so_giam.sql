-- Bài 208 | T03 | Từ chối chỉ số 1.240 sau kỳ 1.250 ở thủ tục và CHECK
-- Chạy bằng Run-Step10.ps1 -Case T03 trên bản sao mới. Không F5 trên CSDL đang học.
IF DB_NAME() NOT LIKE 'ChienT10[_]%' OR SESSION_CONTEXT(N'Test10') IS NULL
    THROW 52000,N'Hãy dùng Run-Step10.ps1 để tạo môi trường thử.',1;
EXEC dbo.sp_RecordMeterReading 1,3,2026,12,1250,48;
BEGIN TRY
    EXEC dbo.sp_RecordMeterReading 1,3,2027,1,1240,56;
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>50115 THROW;
END CATCH;
BEGIN TRY
    INSERT dbo.meter_readings(contract_id,billing_year,billing_month,elec_old,elec_new,water_old,water_new,recorded_by)
    VALUES(1,2027,1,1250,1240,48,56,3);
    THROW 52000,N'Không chặn thao tác sai.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>547 THROW;
END CATCH;
IF EXISTS(SELECT 1 FROM dbo.meter_readings WHERE contract_id=1 AND billing_year=2027)
 THROW 52003,N'Đã lưu chỉ số sai.',1;

