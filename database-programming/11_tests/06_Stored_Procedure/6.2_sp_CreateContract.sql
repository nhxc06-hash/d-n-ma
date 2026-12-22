-- Bước 6.2 | Lập hợp đồng | dbo.sp_CreateContract
-- Bài 37–46 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
-- BƯỚC 6.2 | dbo.sp_CreateContract | Bài 37–46 | DEMO
-- Chọn từ tiêu đề này đến GO cuối phần. Mỗi bài hoàn tác cả dữ liệu chuẩn bị.
-- Bài 37 và 43 trả thêm mã hợp đồng tạm. Hai người lập đồng thời sẽ thử riêng ở bước 10.
-- ==========================================================
USE QuanLyChuoiNhaTro;
IF DB_NAME()<>N'QuanLyChuoiNhaTro' OR @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0
    THROW 51900,N'Mở tab riêng, dùng đúng CSDL và không có giao dịch đang mở.',1;
SET NOCOUNT ON;
IF OBJECT_ID('dbo.sp_CreateContract','P') IS NULL THROW 51900,N'Chạy file 06 trước.',1;
DECLARE @cases TABLE(n int, title nvarchar(120), expected int, actual int, note nvarchar(4000));
INSERT @cases(n,title,expected) VALUES
(37,N'Lập hợp đồng có người ở ghép và dịch vụ',0),
(38,N'Phòng đã thuê',50026),
(39,N'Khách đã có hợp đồng',50030),
(40,N'Quá sức chứa',50027),
(41,N'Sai cơ sở quản lý',50025),
(42,N'Tiền cọc âm',50021),
(43,N'Không đăng ký dịch vụ hoặc ở ghép',0),
(44,N'Dịch vụ không tồn tại',50024),
(45,N'Ngày bắt đầu trong tương lai',50021),
(46,N'Chưa cấp tài khoản khách thuê',50031);
DECLARE @n int=37,@room bigint,@tenant bigint,@members nvarchar(max),@svc nvarchar(max),
        @deposit decimal(18,0),@start date,@end date,@id bigint,@no varchar(30),
        @err int,@msg nvarchar(4000);
WHILE @n<=46
BEGIN
    SELECT @room=25,@tenant=50,@members=N'[26]',@svc=N'[{"service_id":1}]',
        @deposit=3500000,@start=CONVERT(date,GETDATE()),@id=NULL,@err=0,@msg=NULL,
        @no=CONCAT('TC',@n,LEFT(REPLACE(CONVERT(varchar(36),NEWID()),'-',''),22));
    IF @n=38 SELECT @room=1; -- Phòng đã thuê
    IF @n=39 SELECT @tenant=1; -- Khách đã có hợp đồng
    IF @n=40 SELECT @members=N'[26,28,30]'; -- Quá sức chứa
    IF @n=41 SELECT @room=26; -- Sai cơ sở quản lý
    IF @n=42 SELECT @deposit=-1; -- Tiền cọc âm
    IF @n=43 SELECT @members=N'[]',@svc=N'[]'; -- Không đăng ký dịch vụ hoặc ở ghép
    IF @n=44 SELECT @svc=N'[{"service_id":-1}]'; -- Dịch vụ không tồn tại
    IF @n=45 SELECT @start=DATEADD(day,1,CONVERT(date,GETDATE())); -- Ngày bắt đầu trong tương lai
    SET @end=DATEADD(year,1,@start);
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE dbo.staff_users SET is_active=1 WHERE id=2 AND role='MANAGER';
        UPDATE dbo.tenants SET username=@no,password_hash=CONVERT(varchar(64),CRYPT_GEN_RANDOM(32),2),
            is_portal_active=0 WHERE id=50;
        IF @n=46 UPDATE dbo.tenants SET username=NULL,password_hash=NULL WHERE id=50;

        EXEC dbo.sp_CreateContract @contract_no=@no,@room_id=@room,@tenant_id=@tenant,
            @staff_id=2,@start_date=@start,@end_date=@end,@agreed_rent=3500000,
            @deposit_amount=@deposit,@initial_electric=120,@initial_water=8,
            @member_ids=@members,@services=@svc,@contract_id=@id OUTPUT;

        IF NOT EXISTS(SELECT 1 FROM dbo.contracts WHERE id=@id AND contract_no=@no
            AND room_id=@room AND tenant_id=@tenant AND status='ACTIVE' AND deposit_amount=@deposit)
          OR NOT EXISTS(SELECT 1 FROM dbo.rooms WHERE id=@room AND status='OCCUPIED')
          OR NOT EXISTS(SELECT 1 FROM dbo.tenants WHERE id=@tenant AND is_portal_active=1)
          OR NOT EXISTS(SELECT 1 FROM dbo.audit_logs WHERE entity_id=@id AND entity_name='contracts'
                         AND [action]='CREATE' AND staff_id=2 AND branch_id=1)
            THROW 51905,N'Thiếu hợp đồng, trạng thái phòng, tài khoản hoặc nhật ký.',1;
        IF @n=37 AND (NOT EXISTS(SELECT 1 FROM dbo.contract_members WHERE contract_id=@id AND tenant_id=26)
            OR NOT EXISTS(SELECT 1 FROM dbo.contract_services WHERE contract_id=@id AND service_id=1
                           AND quantity=1 AND unit_price=250000))
            THROW 51906,N'Sai người ở ghép hoặc dịch vụ.',1;
        IF @n=43 AND (EXISTS(SELECT 1 FROM dbo.contract_members WHERE contract_id=@id)
            OR EXISTS(SELECT 1 FROM dbo.contract_services WHERE contract_id=@id))
            THROW 51907,N'Phát sinh dữ liệu ngoài đăng ký.',1;
        ROLLBACK TRANSACTION;
    END TRY
    BEGIN CATCH
        SELECT @err=ERROR_NUMBER(),@msg=ERROR_MESSAGE();
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    END CATCH;
    UPDATE @cases SET actual=@err,note=@msg WHERE n=@n;
    SET @n+=1;
END;
SELECT n AS Bai,'6.2' AS Buoc,N'Stored Procedure' AS Loai,N'sp_CreateContract' AS DoiTuong,
    title AS BaiThu,expected AS MaMongDoi,actual AS MaThucTe,
    CASE WHEN expected=actual THEN 'PASS' ELSE 'FAIL' END AS KetQua,note AS ThongBao
FROM @cases ORDER BY n;
GO
