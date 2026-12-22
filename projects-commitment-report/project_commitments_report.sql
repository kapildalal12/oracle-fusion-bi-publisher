SELECT
    /* Project Details */
    p.segment1 AS project_number,
    p.name AS project_name,
    ps.project_status_name AS project_status,
    pt.project_type AS project_type,
    t.task_number,
    t.task_name,
    /* Commitment Identification */
    c.commitment_txn_id,
    DECODE(
        c.commitment_type,
        'INT', 'Internal',
        'EXT', 'External',
        c.commitment_type
    ) AS commitment_type,
    DECODE(
        c.line_type,
        'R', 'Purchase Requisition',
        'P', 'Purchase Order',
        'I', 'Supplier Invoice',
        'L', 'L',
        'T', 'T',
        'E', 'External Commitment',
        c.line_type
    ) AS commitment_line_type,
    c.cmt_number AS commitment_number,
    /* Related Purchase Order Number */
    CASE
        WHEN c.line_type = 'P'
        THEN c.cmt_number
        WHEN c.line_type = 'I'
        THEN (
            SELECT poh_inv.segment1
            FROM ap_invoice_distributions_all aida
            JOIN po_distributions_all pda
                ON pda.po_distribution_id =
                   aida.po_distribution_id
            JOIN po_headers_all poh_inv
                ON poh_inv.po_header_id =
                   pda.po_header_id
            WHERE aida.invoice_distribution_id =
                  c.cmt_distribution_id
        )
        ELSE NULL
    END AS po_number,
    /* PO Document Status */
    CASE
        WHEN c.line_type = 'P'
        THEN poh.document_status
        ELSE NULL
    END AS po_document_status,
    /* PO Line Status */
    CASE
        WHEN c.line_type = 'P'
        THEN pla.line_status
        ELSE NULL
    END AS po_line_status,
    c.cmt_line_number,
    c.cmt_dist_num,
    c.cmt_distribution_id,
    /* Transaction Details */
    pts.user_transaction_source AS transaction_source,
    pet.expenditure_type_name AS expenditure_type,
    c.description AS commitment_description,
    psv.vendor_name AS supplier_name,
    c.cmt_requestor_name AS requestor_name,
    c.cmt_buyer_name AS buyer_name,
    c.cmt_approved_status,
    /* Financial Information */
    c.projfunc_raw_cost,
    c.acct_raw_cost,
    c.denom_raw_cost,
    c.uom_code,
    c.unit_price,
    c.tot_cmt_quantity,
    c.quantity_ordered,
    c.amount_ordered,
    c.quantity_cancelled,
    c.amount_cancelled,
    c.quantity_delivered,
    c.amount_delivered,
    c.quantity_invoiced,
    c.amount_invoiced,
    c.quantity_outstanding_delivery,
    c.amount_outstanding_delivery,
    c.quantity_outstanding_invoice,
    c.amount_outstanding_invoice,
    c.quantity_overbilled,
    c.amount_overbilled,
    /* Dates */
    c.cmt_creation_date,
    c.cmt_approved_date,
    c.cmt_promised_date,
    c.cmt_need_by_date,
    c.creation_date AS record_creation_date,
    c.last_update_date AS record_last_update_date
FROM pjc_commitment_txns c
JOIN pjf_projects_all_vl p
    ON p.project_id = c.project_id
LEFT JOIN pjf_project_statuses_vl ps
    ON ps.project_status_code = p.project_status_code
LEFT JOIN pjf_project_types_vl pt
    ON pt.project_type_id = p.project_type_id
LEFT JOIN pjf_tasks_v t
    ON t.task_id = c.task_id
LEFT JOIN pjf_exp_types_vl pet
    ON pet.expenditure_type_id = c.expenditure_type_id
LEFT JOIN pjf_txn_sources_vl pts
    ON pts.transaction_source_id = c.transaction_source_id
LEFT JOIN poz_suppliers_v psv
    ON psv.vendor_id = c.vendor_id
/* Purchase Order Header */
LEFT JOIN po_headers_all poh
    ON poh.po_header_id = c.cmt_header_id
   AND c.line_type = 'P'
/* Purchase Order Line */
LEFT JOIN po_lines_all pla
    ON pla.po_line_id = c.cmt_line_id
   AND pla.po_header_id = poh.po_header_id
   AND c.line_type = 'P'
WHERE 1 = 1
/* Project Number - LOV returns PROJECT_ID */
AND (
    COALESCE(NULL, :P_PROJECT_NUMBER) IS NULL
    OR c.project_id IN (:P_PROJECT_NUMBER)
)
/* Project Status */
AND (
    COALESCE(NULL, :P_PROJECT_STATUS) IS NULL
    OR p.project_status_code IN (:P_PROJECT_STATUS)
)
/* Commitment Type */
AND (
    COALESCE(NULL, :P_COMMITMENT_TYPE) IS NULL
    OR c.commitment_type IN (:P_COMMITMENT_TYPE)
)
/* Supplier - LOV returns VENDOR_ID */
AND (
    COALESCE(NULL, :P_SUPPLIER) IS NULL
    OR c.vendor_id IN (:P_SUPPLIER)
)
/* Transaction Source - LOV returns TRANSACTION_SOURCE_ID */
AND (
    COALESCE(NULL, :P_TRANSACTION_SOURCE) IS NULL
    OR c.transaction_source_id IN (:P_TRANSACTION_SOURCE)
)
ORDER BY
    p.segment1,
    c.line_type,
    c.cmt_number,
    c.cmt_line_number,
    c.cmt_dist_num
