SELECT
    src.SOURCE_TAX,
    rpt.REPORT_TAX,
    rpt.REPORT_TAX - src.SOURCE_TAX  AS DIFFERENCE,
    rpt.REPORT_ROWS,
    rpt.ROWS_WITH_TAX
FROM
(
    SELECT SUM(s.amount) AS SOURCE_TAX
    FROM   ap_self_assessed_tax_dist_all s
    WHERE  s.self_assessed_flag = 'Y'
    AND    s.charge_applicable_to_dist_id IN
           (SELECT xdl.source_distribution_id_num_1
            FROM   xla_distribution_links xdl
            JOIN   xla_ae_headers xah
                   ON  xah.ae_header_id   = xdl.ae_header_id
                   AND xah.application_id = xdl.application_id
            JOIN   gl_ledgers gl
                   ON  gl.ledger_id = xah.ledger_id
                   AND gl.ledger_category_code = 'PRIMARY'
            WHERE  xdl.application_id = 200
            AND    xdl.source_distribution_type = 'AP_INV_DIST'
            AND    xah.period_name = :P_PERIOD
            AND    xah.gl_transfer_status_code = 'Y'
            AND    xah.accounting_entry_status_code = 'F')
) src
CROSS JOIN
(
    SELECT SUM(self_assessed_tax)   AS REPORT_TAX,
           COUNT(*)                 AS REPORT_ROWS,
           COUNT(self_assessed_tax) AS ROWS_WITH_TAX
    FROM
    (
        WITH
        xla_dist AS (
            SELECT DISTINCT
                   aid.invoice_id,
                   aid.invoice_line_number,
                   aid.invoice_distribution_id,
                   aid.dist_code_combination_id,
                   aid.amount,
                   aid.reversal_flag,
                   aid.parent_reversal_id,
                   xah.accounting_date
            FROM   xla_ae_headers xah
            JOIN   gl_ledgers gl
                   ON  gl.ledger_id = xah.ledger_id
                   AND gl.ledger_category_code = 'PRIMARY'
            JOIN   gl_periods gp
                   ON  gp.period_set_name = gl.period_set_name
                   AND gp.period_type     = gl.accounted_period_type
                   AND gp.period_name     = :P_PERIOD
            JOIN   xla_distribution_links xdl
                   ON  xdl.ae_header_id   = xah.ae_header_id
                   AND xdl.application_id = xah.application_id
                   AND xdl.source_distribution_type = 'AP_INV_DIST'
            JOIN   ap_invoice_distributions_all aid
                   ON  aid.invoice_distribution_id = xdl.source_distribution_id_num_1
            WHERE  xah.application_id = 200
            AND    xah.period_name    = :P_PERIOD
            AND    xah.accounting_date >= gp.start_date
            AND    xah.accounting_date <  gp.end_date + 1
            AND    xah.gl_transfer_status_code      = 'Y'
            AND    xah.accounting_entry_status_code = 'F'
        ),
        line_scope AS (
            SELECT /*+ MATERIALIZE */
                   inv.invoice_id,
                   inv.invoice_num,
                   inv.vendor_id,
                   inv.invoice_type_lookup_code AS transaction_type,
                   ail.line_number,
                   ail.description            AS line_description,
                   ail.line_type_lookup_code,
                   poh.segment1               AS po_number,
                   pol.line_num               AS po_line_number,
                   pol.item_id,
                   pol.category_id
            FROM   ap_invoices_all inv
            JOIN   ap_invoice_lines_all ail
                   ON ail.invoice_id = inv.invoice_id
            LEFT JOIN po_lines_all   pol ON pol.po_line_id   = ail.po_line_id
            LEFT JOIN po_headers_all poh ON poh.po_header_id = ail.po_header_id
            WHERE  inv.invoice_id IN (SELECT xd.invoice_id FROM xla_dist xd)
            AND    inv.invoice_type_lookup_code <> 'PAYMENT REQUEST'
            AND    ail.line_type_lookup_code NOT IN ('TAX', 'RETROTAX')
        ),
        dist_scope AS (
            SELECT xd.invoice_id,
                   xd.invoice_line_number,
                   xd.invoice_distribution_id,
                   xd.dist_code_combination_id,
                   xd.amount,
                   xd.accounting_date
            FROM   xla_dist xd
            JOIN   line_scope ls
                   ON  ls.invoice_id  = xd.invoice_id
                   AND ls.line_number = xd.invoice_line_number
            LEFT JOIN (SELECT DISTINCT invoice_distribution_id FROM xla_dist) xo
                   ON xo.invoice_distribution_id = xd.parent_reversal_id
            LEFT JOIN (SELECT DISTINCT parent_reversal_id FROM xla_dist
                       WHERE parent_reversal_id IS NOT NULL) xr
                   ON xr.parent_reversal_id = xd.invoice_distribution_id
            WHERE  NVL(xd.reversal_flag, 'N') <> 'Y'
               OR  (xo.invoice_distribution_id IS NULL AND xr.parent_reversal_id IS NULL)
        ),
        sa_tax AS (
            SELECT s.charge_applicable_to_dist_id AS item_dist_id,
                   SUM(s.amount)                  AS total_tax
            FROM   ap_self_assessed_tax_dist_all s
            WHERE  s.invoice_id IN (SELECT invoice_id FROM line_scope)
            AND    s.self_assessed_flag = 'Y'
            GROUP  BY s.charge_applicable_to_dist_id
        ),
        line_acct AS (
            SELECT d.invoice_id,
                   d.invoice_line_number,
                   d.dist_code_combination_id,
                   d.accounting_date,
                   SUM(d.amount)     AS line_amount,
                   SUM(t.total_tax)  AS total_tax
            FROM   dist_scope d
            LEFT JOIN sa_tax t ON t.item_dist_id = d.invoice_distribution_id
            GROUP  BY d.invoice_id, d.invoice_line_number,
                      d.dist_code_combination_id, d.accounting_date
        )
        SELECT NULLIF(la.total_tax, 0) AS self_assessed_tax
        FROM   line_acct la
        JOIN   line_scope ls
               ON  ls.invoice_id  = la.invoice_id
               AND ls.line_number = la.invoice_line_number
        JOIN   poz_suppliers_v poz      ON poz.vendor_id = ls.vendor_id
        JOIN   gl_code_combinations gcc ON gcc.code_combination_id = la.dist_code_combination_id
    )
) rpt
