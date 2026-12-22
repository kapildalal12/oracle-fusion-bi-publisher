SELECT DISTINCT
    DECODE(
        commitment_type,
        'INT', 'Internal',
        'EXT', 'External',
        commitment_type
    ) AS display_value,
    commitment_type AS return_value
FROM pjc_commitment_txns
ORDER BY display_value
