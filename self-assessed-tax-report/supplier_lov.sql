SELECT poz.vendor_name, poz.vendor_id
FROM   poz_suppliers_v poz
WHERE  EXISTS (SELECT 1 FROM ap_invoices_all ai
               WHERE ai.vendor_id = poz.vendor_id
               AND   ai.invoice_type_lookup_code <> 'PAYMENT REQUEST')
ORDER  BY poz.vendor_name
