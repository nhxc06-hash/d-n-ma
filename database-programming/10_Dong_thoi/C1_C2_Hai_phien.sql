

/*
THỬ ĐỒNG THỜI • 6.5 và 6.6 • Chỉ chạy từng phần trên bản DEMO dùng một lần.
Không chọn CSDL đang học. Hai cửa sổ A và B phải cùng chọn bản sao mới.
Hai kịch bản thủ công này có COMMIT để phiên B thấy dữ liệu của A.
Chuẩn bị một lần trên bản sao đã chạy 01, 02, 05 dữ liệu, 03–06 của Chiến:
    UPDATE dbo.staff_users SET is_active=1 WHERE id IN (2,3);
    EXEC dbo.sp_RecordMeterReading 1,3,2026,12,720,48;

C1 | sp_GenerateMonthlyInvoice
    -- A: chạy hai lệnh sau, giữ giao dịch mở
    BEGIN TRAN;
    EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231';
    -- B: chạy riêng dòng dưới. Phiên B phải chờ.
    EXEC dbo.sp_GenerateMonthlyInvoice 1,2,'20261201','20261231';
    -- A: chạy riêng dòng dưới. B phải báo 50121.
    COMMIT;

C2 | sp_RecordPayment | tiếp sau C1
    -- A: chạy ba lệnh sau
    BEGIN TRAN;
    DECLARE @idA bigint=(SELECT id FROM dbo.invoices WHERE contract_id=1 AND billing_month=12 AND billing_year=2026);
    EXEC dbo.sp_RecordPayment @idA,3,3000000,'CASH';
    -- B: chạy hai lệnh sau. Phiên B phải chờ.
    DECLARE @idB bigint=(SELECT id FROM dbo.invoices WHERE contract_id=1 AND billing_month=12 AND billing_year=2026);
    EXEC dbo.sp_RecordPayment @idB,3,3000000,'CASH';
    -- A: chạy riêng dòng dưới. B phải báo 50132.
    COMMIT;
    -- Kiểm tra kết quả. Mong đợi 1 hóa đơn, tổng 4406000, đã thu 3000000.
    SELECT COUNT(*) AS so_hoa_don,SUM(total_amount) AS tong,SUM(paid_amount) AS da_thu
    FROM dbo.invoices WHERE contract_id=1 AND billing_month=12 AND billing_year=2026;
*/

