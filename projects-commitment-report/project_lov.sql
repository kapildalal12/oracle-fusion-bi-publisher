SELECT DISTINCT
    p.segment1 AS display_value,
    p.project_id AS return_value
FROM pjf_projects_all_vl p
JOIN pjc_commitment_txns c
    ON c.project_id = p.project_id
ORDER BY display_value
