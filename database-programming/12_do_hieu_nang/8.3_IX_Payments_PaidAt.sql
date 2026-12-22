SELECT id,paid_at,invoice_id,amount
FROM dbo.payments
WHERE paid_at>='20261201' AND paid_at<'20270101'
OPTION (MAXDOP 1);
