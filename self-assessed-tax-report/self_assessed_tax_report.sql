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
    SELECT 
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
    AND    (COALESCE(NULL, :P_VENDOR) IS NULL OR inv.vendor_id IN (:P_VENDOR))
    AND    (:P_INVOICE_ID IS NULL OR inv.invoice_id = :P_INVOICE_ID)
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
           SUM(s.amount)                  AS total_tax,
           LISTAGG(DISTINCT zrd.tax_regime_code || ' / ' || zrd.tax ||
                   ' @ ' || zrd.tax_rate || '%', '; ')
               WITHIN GROUP (ORDER BY zrd.tax_regime_code || ' / ' || zrd.tax ||
                   ' @ ' || zrd.tax_rate || '%') AS tax_detail
    FROM   ap_self_assessed_tax_dist_all s
    LEFT JOIN zx_rec_nrec_dist zrd
           ON zrd.rec_nrec_tax_dist_id = s.detail_tax_dist_id
    WHERE  s.invoice_id IN (SELECT invoice_id FROM line_scope)
    AND    s.self_assessed_flag = 'Y'
    GROUP  BY s.charge_applicable_to_dist_id
),
line_acct AS (
    SELECT d.invoice_id,
           d.invoice_line_number,
           d.dist_code_combination_id,
           d.accounting_date,
           SUM(d.amount)      AS line_amount,
           SUM(t.total_tax)   AS total_tax,
           MAX(t.tax_detail)  AS tax_detail
    FROM   dist_scope d
    LEFT JOIN sa_tax t ON t.item_dist_id = d.invoice_distribution_id
    GROUP  BY d.invoice_id, d.invoice_line_number,
              d.dist_code_combination_id, d.accounting_date
),
master_org AS (
    SELECT iop.organization_id
    FROM   inv_org_parameters iop
    WHERE  iop.organization_id = iop.master_organization_id
),
deep_link AS (
    SELECT 'https://' || external_virtual_host AS link
    FROM   fusion.ask_deployed_domains
    WHERE  deployed_domain_name = 'FADomain'
)
SELECT la.accounting_date,
       poz.segment1                                AS supplier_number,
       poz.vendor_name                             AS supplier_name,
       ls.invoice_num                              AS invoice_number,
       ls.transaction_type,
       ls.line_number                              AS invoice_line_number,
       ls.line_type_lookup_code                    AS line_type,
       la.line_amount,
       esi.item_number,
       NVL(esi.description, ls.line_description)  AS item_description,
       ecv.category_name                           AS purchasing_category,
       ls.po_number,
       ls.po_line_number,
       gcc.segment1 || '-' || gcc.segment2 || '-' || gcc.segment3 || '-' ||
       gcc.segment4 || '-' || gcc.segment5 || '-' || gcc.segment6
                                                   AS charge_account,
       NULLIF(la.total_tax, 0)                     AS self_assessed_tax,
       la.tax_detail,
       dl.link || '/fscmUI/faces/deeplink?objType=AP_VIEWINVOICE&action=VIEW&objKey=InvoiceId='
              || ls.invoice_id                     AS invoice_link
FROM   line_acct la
JOIN   line_scope ls
       ON  ls.invoice_id  = la.invoice_id
       AND ls.line_number = la.invoice_line_number
JOIN   poz_suppliers_v poz      ON poz.vendor_id = ls.vendor_id
JOIN   gl_code_combinations gcc ON gcc.code_combination_id = la.dist_code_combination_id
CROSS JOIN deep_link dl
LEFT JOIN egp_categories_vl ecv ON ecv.category_id = ls.category_id
LEFT JOIN egp_system_items_vl esi
       ON  esi.inventory_item_id = ls.item_id
       AND esi.organization_id IN (SELECT organization_id FROM master_org)
ORDER  BY la.accounting_date,
          poz.vendor_name,
          ls.invoice_num,
          ls.line_number,
          charge_account
