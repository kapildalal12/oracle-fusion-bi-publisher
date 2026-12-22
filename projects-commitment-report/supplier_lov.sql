SELECT DISTINCT
    psv.vendor_name AS display_value,
    psv.vendor_id AS return_value
FROM pjc_commitment_txns c
JOIN poz_suppliers_v psv
    ON psv.vendor_id = c.vendor_id
ORDER BY display_value
