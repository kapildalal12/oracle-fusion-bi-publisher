SELECT DISTINCT
    ps.project_status_name AS display_value,
    ps.project_status_code AS return_value
FROM pjf_project_statuses_vl ps
JOIN pjf_projects_all_vl p
    ON p.project_status_code = ps.project_status_code
JOIN pjc_commitment_txns c
    ON c.project_id = p.project_id
ORDER BY display_value
