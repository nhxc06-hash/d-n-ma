SELECT id,contract_id,elec_new-elec_old+elec_replaced_usage AS dien,water_new-water_old+water_replaced_usage AS nuoc
FROM dbo.meter_readings
WHERE billing_year=2026 AND billing_month=11
OPTION (MAXDOP 1);
