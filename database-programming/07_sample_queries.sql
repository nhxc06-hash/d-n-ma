-- Ngô Hồng Xuân Chiến | Bước 7 | Q01–Q10 | SQL Server
-- F5 cả file hoặc chọn từng khối từ USE đến GO. Chỉ đọc.
-- Tham số mẫu cho DEMO. Q03 và Q05 dùng ngày máy chủ. Tiền tính bằng VNĐ.
-- Service phải kiểm tra quyền xem cơ sở của A02. A01 được xem toàn chuỗi.

-- ==========================================================
-- Q01 | Tình trạng phòng và khách đại diện tại một cơ sở
-- ==========================================================
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @branch_id bigint=3;
SELECT r.room_code, r.floor_no, r.status,
       CASE r.status WHEN 'AVAILABLE' THEN N'Trống' WHEN 'OCCUPIED' THEN N'Đang thuê'
                     WHEN 'MAINTENANCE' THEN N'Bảo trì' END AS tinh_trang,
       t.full_name AS khach_dai_dien, c.contract_no
FROM dbo.rooms r
LEFT JOIN dbo.contracts c ON c.room_id=r.id AND c.status='ACTIVE'
LEFT JOIN dbo.tenants t ON t.id=c.tenant_id
WHERE r.branch_id=@branch_id
ORDER BY room_code;
IF @@ROWCOUNT=0 PRINT N'Q01 • Không có dữ liệu phù hợp.';
GO

-- ==========================================================
-- Q02 | Chi tiết hóa đơn và từng lần thu tiền của một phòng
-- ==========================================================
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @branch_id bigint=1, @room_code varchar(20)='P201', @year int=2026, @month int=11;
-- Hai loại dòng riêng để 4 khoản phí và 2 phiếu thu không nhân thành 8 dòng.
-- Dùng cả số hợp đồng vì một phòng có thể đổi khách giữa tháng.
;WITH hd AS (
    SELECT i.id, i.invoice_no, c.contract_no, i.status
    FROM dbo.rooms r JOIN dbo.contracts c ON c.room_id=r.id
    JOIN dbo.invoices i ON i.contract_id=c.id
    WHERE r.branch_id=@branch_id AND r.room_code=@room_code
      AND i.billing_year=@year AND i.billing_month=@month AND i.status<>'CANCELLED'
), chi_tiet AS (
    SELECT h.invoice_no,h.contract_no,h.status,1 AS nhom,l.line_no AS dong,
           l.line_type AS loai,l.description AS noi_dung,l.quantity,l.unit_price,
           l.line_amount AS phat_sinh,NULL AS ngay_thu,NULL AS da_thu
    FROM hd h JOIN dbo.invoice_lines l ON l.invoice_id=h.id
    UNION ALL
    SELECT h.invoice_no,h.contract_no,h.status,2,p.id,p.payment_method,p.receipt_no,
           NULL,NULL,NULL,p.paid_at,p.amount
    FROM hd h LEFT JOIN dbo.payments p ON p.invoice_id=h.id
    WHERE p.id IS NOT NULL
)
SELECT * FROM chi_tiet
ORDER BY invoice_no,nhom,ngay_thu,dong;
IF @@ROWCOUNT=0 PRINT N'Q02 • Không có dữ liệu phù hợp.';
GO

-- ==========================================================
-- Q03 | Doanh thu từng cơ sở trong 12 tháng, kể cả tháng không phát sinh
-- ==========================================================
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @as_of date=CONVERT(date,GETDATE()), @branch_id bigint=NULL;
-- Mốc là tháng cuối báo cáo. DEMO có thể chọn '20261231'.
DECLARE @end date=DATEADD(day,1,EOMONTH(@as_of));
DECLARE @start date=DATEADD(month,-12,@end);
;WITH thang AS (
    SELECT DATEADD(month,n,@start) AS ky
    FROM (VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11)) v(n)
), dong_tien AS (
    SELECT r.branch_id,DATEFROMPARTS(i.billing_year,i.billing_month,1) AS ky,
           'B' AS loai,i.total_amount AS tien
    FROM dbo.invoices i JOIN dbo.contracts c ON c.id=i.contract_id
    JOIN dbo.rooms r ON r.id=c.room_id
    WHERE i.status<>'CANCELLED' AND i.period_from>=@start AND i.period_from<@end
    UNION ALL
    SELECT r.branch_id,DATEFROMPARTS(YEAR(p.paid_at),MONTH(p.paid_at),1),'P',p.amount
    FROM dbo.payments p JOIN dbo.invoices i ON i.id=p.invoice_id
    JOIN dbo.contracts c ON c.id=i.contract_id JOIN dbo.rooms r ON r.id=c.room_id
    WHERE i.status<>'CANCELLED' AND p.paid_at>=@start AND p.paid_at<@end
)
SELECT b.id AS branch_id,b.name AS co_so,t.ky,
       SUM(CASE WHEN d.loai='B' THEN d.tien ELSE 0 END) AS phat_sinh,
       SUM(CASE WHEN d.loai='P' THEN d.tien ELSE 0 END) AS thuc_thu
FROM dbo.branches b CROSS JOIN thang t
LEFT JOIN dong_tien d ON d.branch_id=b.id AND d.ky=t.ky
WHERE @branch_id IS NULL OR b.id=@branch_id
GROUP BY b.id,b.name,t.ky
ORDER BY branch_id,ky;
IF @@ROWCOUNT=0 PRINT N'Q03 • Không có dữ liệu phù hợp.';
GO

-- ==========================================================
-- Q04 | Top 10 phòng theo từng loại điện, nước trong kỳ
-- ==========================================================
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @year int=2026,@month int=11,@branch_id bigint=NULL;
-- Không cộng kWh với m³. Khi bằng nhau, ưu tiên ID nhỏ để mỗi danh sách có tối đa 10 phòng.
;WITH dung AS (
    SELECT r.branch_id,r.id,r.room_code,
           SUM(m.elec_new-m.elec_old+m.elec_replaced_usage) AS dien,
           SUM(m.water_new-m.water_old+m.water_replaced_usage) AS nuoc
    FROM dbo.meter_readings m JOIN dbo.contracts c ON c.id=m.contract_id
    JOIN dbo.rooms r ON r.id=c.room_id
    WHERE m.billing_year=@year AND m.billing_month=@month
      AND (@branch_id IS NULL OR r.branch_id=@branch_id)
    GROUP BY r.branch_id,r.id,r.room_code
), hang AS (
    SELECT d.branch_id,d.room_code,v.loai,v.don_vi,v.luong,
           ROW_NUMBER() OVER(PARTITION BY v.loai ORDER BY v.luong DESC,d.id) AS vi_tri,
           RANK() OVER(PARTITION BY d.branch_id,v.loai ORDER BY v.luong DESC) AS hang_tai_co_so
    FROM dung d CROSS APPLY (VALUES('ELECTRIC',N'kWh',d.dien),('WATER',N'm³',d.nuoc)) v(loai,don_vi,luong)
)
SELECT * FROM hang WHERE vi_tri<=10
ORDER BY loai,vi_tri;
IF @@ROWCOUNT=0 PRINT N'Q04 • Không có dữ liệu phù hợp.';
GO

-- ==========================================================
-- Q05 | Công nợ quá hạn hiện còn theo khách, phòng và hóa đơn
-- ==========================================================
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @as_of date=CONVERT(date,GETDATE()),@branch_id bigint=NULL;
-- Dùng số dư hiện tại. @as_of là ngày tính số ngày trễ, không phục dựng lịch sử thu.
SELECT r.branch_id,r.room_code,t.full_name,t.phone,i.invoice_no,i.due_date,
       DATEDIFF(day,i.due_date,@as_of) AS ngay_tre,
       SUM(i.total_amount-i.paid_amount) AS con_no
FROM dbo.invoices i JOIN dbo.contracts c ON c.id=i.contract_id
JOIN dbo.rooms r ON r.id=c.room_id JOIN dbo.tenants t ON t.id=c.tenant_id
WHERE i.status NOT IN ('PAID','CANCELLED') AND i.due_date<@as_of
  AND (@branch_id IS NULL OR r.branch_id=@branch_id)
GROUP BY r.branch_id,r.room_code,t.full_name,t.phone,i.invoice_no,i.due_date
HAVING SUM(i.total_amount-i.paid_amount)>0
ORDER BY ngay_tre DESC,con_no DESC,invoice_no;
IF @@ROWCOUNT=0 PRINT N'Q05 • Không có dữ liệu phù hợp.';
GO

-- ==========================================================
-- Q06 | Cơ sở có tỷ lệ lấp đầy cao hơn toàn chuỗi
-- ==========================================================
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
-- Tỷ lệ toàn chuỗi = tổng phòng đang thuê / tổng phòng, tính cả phòng bảo trì.
-- So sánh trước khi làm tròn. Bộ DEMO có 3 cơ sở cùng 80% nên trả 0 dòng.
;WITH thong_ke AS (
    SELECT branch_id,COUNT_BIG(*) AS so_phong,
           SUM(CONVERT(bigint,CASE WHEN status='OCCUPIED' THEN 1 ELSE 0 END)) AS dang_thue
    FROM dbo.rooms GROUP BY branch_id
), chuoi AS (
    SELECT SUM(dang_thue) AS da_thue,SUM(so_phong) AS tong FROM thong_ke
)
SELECT b.id AS branch_id,b.name AS co_so,t.so_phong,t.dang_thue,
       CAST(100.0*t.dang_thue/t.so_phong AS decimal(5,2)) AS ty_le,
       CAST(100.0*c.da_thue/c.tong AS decimal(5,2)) AS ty_le_chuoi
FROM thong_ke t JOIN dbo.branches b ON b.id=t.branch_id CROSS JOIN chuoi c
WHERE CAST(t.dang_thue AS decimal(19,0))*c.tong>CAST(c.da_thue AS decimal(19,0))*t.so_phong
ORDER BY ty_le DESC,branch_id;
IF @@ROWCOUNT=0 PRINT N'Q06 • Không có dữ liệu phù hợp.';
GO

-- ==========================================================
-- Q07 | Đối soát tiền cọc theo cơ sở
-- ==========================================================
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @branch_id bigint=NULL;
-- Mỗi hợp đồng được cộng một lần, không nối người ở ghép hoặc dịch vụ.
;WITH quy AS (
    SELECT b.id AS branch_id,b.name AS co_so,
        SUM(COALESCE(c.deposit_amount,0)) AS da_nhan,
        SUM(CASE WHEN c.status='ACTIVE' THEN c.deposit_amount ELSE 0 END) AS dang_giu,
        SUM(CASE WHEN c.status='TERMINATED' THEN c.deposit_deduction ELSE 0 END) AS khau_tru,
        SUM(CASE WHEN c.status='TERMINATED' THEN c.refund_amount ELSE 0 END) AS da_hoan
    FROM dbo.branches b LEFT JOIN dbo.rooms r ON r.branch_id=b.id
    LEFT JOIN dbo.contracts c ON c.room_id=r.id
    WHERE @branch_id IS NULL OR b.id=@branch_id
    GROUP BY b.id,b.name
)
SELECT *,da_nhan-dang_giu-khau_tru-da_hoan AS chenh_lech FROM quy
ORDER BY branch_id;
IF @@ROWCOUNT=0 PRINT N'Q07 • Không có dữ liệu phù hợp.';
GO

-- ==========================================================
-- Q08 | Chi phí sự cố đã hoàn thành theo loại lỗi và bên chịu phí
-- ==========================================================
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @branch_id bigint=NULL,@from date='20260101',@until date='20270101';
-- Khoảng báo cáo tính từ @from đến trước @until.
IF @from IS NULL OR @until IS NULL OR @from>=@until THROW 50708,N'Khoảng thời gian không hợp lệ.',1;
SELECT GROUPING(t.category) AS la_tong,
       CASE WHEN GROUPING(t.category)=1 THEN N'Tổng cộng' ELSE t.category END AS loai_loi,
       COUNT_BIG(*) AS so_phieu,
       COALESCE(SUM(CASE WHEN t.payer_type='OWNER' THEN t.repair_cost ELSE 0 END),0) AS chu_tra,
       COALESCE(SUM(CASE WHEN t.payer_type='TENANT' THEN t.repair_cost ELSE 0 END),0) AS khach_tra,
       COALESCE(SUM(t.repair_cost),0) AS tong_phi
FROM dbo.maintenance_tickets t JOIN dbo.rooms r ON r.id=t.room_id
WHERE t.status='RESOLVED' AND t.resolved_at>=@from AND t.resolved_at<@until
  AND (@branch_id IS NULL OR r.branch_id=@branch_id)
GROUP BY ROLLUP(t.category)
ORDER BY la_tong,loai_loi;
IF @@ROWCOUNT=0 PRINT N'Q08 • Không có dữ liệu phù hợp.';
GO

-- ==========================================================
-- Q09 | Biến động giá phòng, điện và nước của một cơ sở
-- ==========================================================
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @branch_id bigint=1;
-- So sánh từng loại phòng riêng, không trộn giá điện với nước.
;WITH gia AS (
    SELECT branch_id,'RENT' AS loai,room_type_id,valid_from,valid_to,monthly_price AS don_gia
    FROM dbo.room_rates WHERE branch_id=@branch_id
    UNION ALL
    SELECT branch_id,utility_type,NULL,valid_from,valid_to,unit_price
    FROM dbo.utility_rates WHERE branch_id=@branch_id
), lich_su AS (
    SELECT *,LAG(don_gia) OVER(PARTITION BY branch_id,loai,room_type_id ORDER BY valid_from) AS gia_truoc,
           LEAD(valid_from) OVER(PARTITION BY branch_id,loai,room_type_id ORDER BY valid_from) AS lan_doi_tiep
    FROM gia
)
SELECT g.*,rt.name AS loai_phong,g.don_gia-g.gia_truoc AS chenh_lech
FROM lich_su g LEFT JOIN dbo.room_types rt ON rt.id=g.room_type_id
ORDER BY loai,room_type_id,valid_from;
IF @@ROWCOUNT=0 PRINT N'Q09 • Không có dữ liệu phù hợp.';
GO

-- ==========================================================
-- Q10 | Lợi nhuận gộp vận hành từng tháng và cơ sở
-- ==========================================================
USE QuanLyChuoiNhaTro;
GO
SET NOCOUNT ON;
DECLARE @branch_id bigint=NULL,@from date='20260101',@until date='20270101';
-- Chọn ngày đầu tháng, không gồm @until. Chỉ tiêu chính = phát sinh trừ toàn bộ phí sửa chữa.
-- Hiển thị thêm thực thu để đối chiếu. Không tính cọc hoặc cộng lại phụ thu đã nằm trong hóa đơn.
IF @from IS NULL OR @until IS NULL OR @from>=@until OR DAY(@from)<>1 OR DAY(@until)<>1
    THROW 50710,N'Chọn hai đầu tháng theo thứ tự tăng dần.',1;
;WITH doanh_thu AS (
    SELECT branch_id,DATEFROMPARTS(revenue_year,revenue_month,1) AS ky,
           total_billed AS phat_sinh,total_collected AS thuc_thu
    FROM dbo.v_MonthlyBranchRevenue
    WHERE (@branch_id IS NULL OR branch_id=@branch_id)
      AND DATEFROMPARTS(revenue_year,revenue_month,1)>=@from
      AND DATEFROMPARTS(revenue_year,revenue_month,1)<@until
), sua_chua AS (
    SELECT r.branch_id,DATEFROMPARTS(YEAR(t.resolved_at),MONTH(t.resolved_at),1) AS ky,
           SUM(t.repair_cost) AS chi_phi
    FROM dbo.maintenance_tickets t JOIN dbo.rooms r ON r.id=t.room_id
    WHERE t.status='RESOLVED' AND t.resolved_at>=@from AND t.resolved_at<@until
      AND (@branch_id IS NULL OR r.branch_id=@branch_id)
    GROUP BY r.branch_id,DATEFROMPARTS(YEAR(t.resolved_at),MONTH(t.resolved_at),1)
), bao_cao AS (
    SELECT COALESCE(d.branch_id,s.branch_id) AS branch_id,COALESCE(d.ky,s.ky) AS ky,
           COALESCE(d.phat_sinh,0) AS phat_sinh,COALESCE(d.thuc_thu,0) AS thuc_thu,
           COALESCE(s.chi_phi,0) AS chi_phi
    FROM doanh_thu d FULL OUTER JOIN sua_chua s ON s.branch_id=d.branch_id AND s.ky=d.ky
)
SELECT b.name AS co_so,k.*,k.phat_sinh-k.chi_phi AS loi_nhuan_gop
FROM bao_cao k JOIN dbo.branches b ON b.id=k.branch_id
ORDER BY branch_id,ky;
IF @@ROWCOUNT=0 PRINT N'Q10 • Không có dữ liệu phù hợp.';
GO

