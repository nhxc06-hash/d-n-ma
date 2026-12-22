-- Bước 6.4 | Ghi chỉ số | dbo.sp_RecordMeterReading
-- Bài 53–60 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
-- BƯỚC 6.4 | dbo.sp_RecordMeterReading | Bài 53–60
-- Chạy riêng từ tiêu đề đến GO. Dùng bộ DEMO gốc, mọi ca đều ROLLBACK.
-- ==========================================================
USE QuanLyChuoiNhaTro;
IF DB_NAME()<>N'QuanLyChuoiNhaTro' OR @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0
    THROW 51900,N'Mở tab riêng và chọn đúng CSDL.',1;
SET NOCOUNT ON;
DECLARE @results TABLE(n int, title nvarchar(150), expected int, actual int, note nvarchar(4000));
DECLARE @inv bigint,@inv2 bigint,@ticket bigint,@err int,@msg nvarchar(4000),@last bigint;

-- Bài 53 | Lấy chỉ số cũ và sửa kỳ mới nhất
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,721,48,@edit=1;
    IF NOT (EXISTS(SELECT 1 FROM dbo.meter_readings WHERE contract_id=1 AND billing_month=12 AND elec_old=600 AND elec_new=721 AND water_old=40))
        THROW 51909,N'Kết quả nghiệp vụ sai.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.audit_logs WHERE id>@last AND branch_id=1 AND [action]='UPDATE' AND entity_name='meter_readings')
        THROW 51910,N'Thiếu nhật ký nghiệp vụ.',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(53,N'Lấy chỉ số cũ và sửa kỳ mới nhất',0,@err,@msg);

-- Bài 54 | Chặn chỉ số giảm
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,599,48;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(54,N'Chặn chỉ số giảm',50115,@err,@msg);

-- Bài 55 | Không ghi trùng kỳ
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(55,N'Không ghi trùng kỳ',50112,@err,@msg);

-- Bài 56 | Thay đồng hồ có ghi chú
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,12,48,N'Thay công tơ',10,0,2;
    IF NOT (EXISTS(SELECT 1 FROM dbo.meter_readings WHERE contract_id=1 AND billing_month=12 AND elec_new-elec_old+elec_replaced_usage=20))
        THROW 51909,N'Kết quả nghiệp vụ sai.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.audit_logs WHERE id>@last AND branch_id=1 AND [action]='CREATE' AND entity_name='meter_readings')
        THROW 51910,N'Thiếu nhật ký nghiệp vụ.',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(56,N'Thay đồng hồ có ghi chú',0,@err,@msg);

-- Bài 57 | Thiếu ghi chú thay công tơ
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,12,48,NULL,10,0,2;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(57,N'Thiếu ghi chú thay công tơ',50114,@err,@msg);

-- Bài 58 | Không sửa kỳ đã chốt
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,11,601,41,@edit=1;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(58,N'Không sửa kỳ đã chốt',50113,@err,@msg);

-- Bài 59 | Không sửa kỳ cũ
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 1,3,2026,10,500,41,@edit=1;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(59,N'Không sửa kỳ cũ',50111,@err,@msg);

-- Bài 60 | Nhân viên khác cơ sở
SELECT @inv=NULL,@inv2=NULL,@ticket=NULL,@err=0,@msg=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);
    SELECT @last=COALESCE(MAX(id),0) FROM dbo.audit_logs;
    EXEC dbo.sp_RecordMeterReading 2,3,2026,12,720,48;
    
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @results VALUES(60,N'Nhân viên khác cơ sở',50100,@err,@msg);

SELECT n AS Bai,'6.4' AS Buoc,N'Stored Procedure' AS Loai,N'sp_RecordMeterReading' AS DoiTuong,
    title AS BaiThu,expected AS MaMongDoi,actual AS MaThucTe,
    CASE WHEN expected=actual THEN 'PASS' ELSE 'FAIL' END AS KetQua,note AS ThongBao
FROM @results ORDER BY n;
GO
