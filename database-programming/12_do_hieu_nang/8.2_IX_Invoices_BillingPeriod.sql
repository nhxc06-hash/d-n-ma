SELECT id,contract_id,invoice_no,total_amount,paid_amount,due_date
FROM dbo.invoices
WHERE billing_year=2026 AND billing_month=11 AND status='UNPAID'
OPTION (MAXDOP 1);
