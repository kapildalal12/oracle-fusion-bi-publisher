SELECT ai.invoice_num, ai.invoice_id
FROM   ap_invoices_all ai
WHERE  ai.invoice_type_lookup_code <> 'PAYMENT REQUEST'
AND    ai.vendor_id IN (:P_VENDOR)
ORDER BY ai.invoice_num
