SELECT DISTINCT
    pts.user_transaction_source AS display_value,
    pts.transaction_source_id AS return_value
FROM pjc_commitment_txns c
JOIN pjf_txn_sources_vl pts
    ON pts.transaction_source_id = c.transaction_source_id
ORDER BY display_value
