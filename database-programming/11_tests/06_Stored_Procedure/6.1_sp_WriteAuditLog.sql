-- Bước 6.1 | Nhật ký | dbo.sp_WriteAuditLog
-- Bài 32–36 • DEMO • Chạy toàn bộ file bằng F5
SET QUOTED_IDENTIFIER ON;
USE QuanLyChuoiNhaTro;
IF DB_NAME() <> N'QuanLyChuoiNhaTro' OR @@TRANCOUNT <> 0 OR (@@OPTIONS & 2)<>0
    THROW 51900,N'Mở tab mới, đúng CSDL và không có giao dịch đang mở.',1;
DECLARE @audit TABLE(stt int, buoc varchar(8), doi_tuong sysname, test nvarchar(100), expected int, actual int, msg nvarchar(4000));
DECLARE @tag nvarchar(50)=CONVERT(nvarchar(36),NEWID()), @code int, @note nvarchar(4000);
-- Bài 32 | Nhân viên ghi nhật ký
SELECT @code=0,@note=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_WriteAuditLog @action='TEST', @entity_name='contracts',
        @entity_id=1, @branch_id=1, @staff_id=1, @detail=@tag;
    IF (SELECT COUNT(*) FROM dbo.audit_logs WHERE detail=@tag AND staff_id=1 AND tenant_id IS NULL
        AND branch_id=1 AND [action]='TEST' AND entity_name='contracts' AND entity_id=1
        AND created_at IS NOT NULL) <> 1
        THROW 51904,N'Nhật ký thiếu hoặc sai dữ liệu.',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @code=ERROR_NUMBER(),@note=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @audit VALUES (32,'6.1',N'sp_WriteAuditLog',N'Nhân viên ghi nhật ký',0,@code,@note);

-- Bài 33 | Khách thuê ghi nhật ký
SELECT @code=0,@note=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_WriteAuditLog @action='TEST', @entity_name='contracts',
        @entity_id=1, @branch_id=1, @tenant_id=1, @detail=@tag;
    IF (SELECT COUNT(*) FROM dbo.audit_logs WHERE detail=@tag AND tenant_id=1 AND staff_id IS NULL
        AND branch_id=1 AND [action]='TEST' AND entity_name='contracts' AND entity_id=1
        AND created_at IS NOT NULL) <> 1
        THROW 51904,N'Nhật ký thiếu hoặc sai dữ liệu.',1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @code=ERROR_NUMBER(),@note=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @audit VALUES (33,'6.1',N'sp_WriteAuditLog',N'Khách thuê ghi nhật ký',0,@code,@note);

-- Bài 34 | Thiếu người thực hiện
SELECT @code=0,@note=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_WriteAuditLog @action='TEST', @entity_name='contracts',
        @entity_id=1, @branch_id=1, @staff_id=NULL, @detail=@tag;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @code=ERROR_NUMBER(),@note=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @audit VALUES (34,'6.1',N'sp_WriteAuditLog',N'Thiếu người thực hiện',50019,@code,@note);

-- Bài 35 | Hai người thực hiện
SELECT @code=0,@note=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_WriteAuditLog @action='TEST', @entity_name='contracts',
        @entity_id=1, @branch_id=1, @staff_id=1, @tenant_id=1, @detail=@tag;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @code=ERROR_NUMBER(),@note=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @audit VALUES (35,'6.1',N'sp_WriteAuditLog',N'Hai người thực hiện',50019,@code,@note);

-- Bài 36 | Thiếu thao tác
SELECT @code=0,@note=NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_WriteAuditLog @action='', @entity_name='contracts',
        @entity_id=1, @branch_id=1, @staff_id=1, @detail=@tag;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SELECT @code=ERROR_NUMBER(),@note=ERROR_MESSAGE();
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
INSERT @audit VALUES (36,'6.1',N'sp_WriteAuditLog',N'Thiếu thao tác',50020,@code,@note);

SELECT stt AS Bai, buoc AS Buoc, N'Stored Procedure' AS Loai, doi_tuong AS DoiTuong, test AS BaiThu, expected AS MaMongDoi, actual AS MaThucTe,
    CASE WHEN expected=actual THEN 'PASS' ELSE 'FAIL' END AS KetQua, msg AS ThongBao
FROM @audit ORDER BY stt;
GO
