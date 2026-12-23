WITH filtered_rsl AS
(
    SELECT
        rsl.shipment_line_id,
        rsl.shipment_header_id,
        rsl.po_header_id,
        rsl.po_line_id,
        rsl.to_organization_id,
        rsl.item_id,
        rsl.uom_code,
        rsl.routing_header_id,
        rsl.quantity_shipped,
        rsl.quantity_received,
        rsl.quantity_delivered
    FROM rcv_shipment_lines rsl
    WHERE rsl.routing_header_id IN (1, 2)
      AND rsl.po_header_id IS NOT NULL
      AND rsl.po_line_id IS NOT NULL
      AND rsl.quantity_received IS NOT NULL
      AND rsl.quantity_received - NVL(rsl.quantity_delivered, 0) > 0
      AND rsl.to_organization_id IN (:P_RCV_ORG_ID)
),
first_receive_txn AS
(
    SELECT
        rt.shipment_line_id,
        MIN(rt.transaction_date) AS receipt_txn_date
    FROM rcv_transactions rt
    JOIN filtered_rsl frsl
      ON frsl.shipment_line_id = rt.shipment_line_id
    WHERE rt.transaction_type = 'RECEIVE'
    GROUP BY rt.shipment_line_id
)
SELECT
        poh.segment1 AS po_number ,
        pol.line_num AS po_line ,
        esi.item_number AS item_number ,
        NVL(esi.description, pol.item_description) AS item_description,
        pol.quantity AS quantity_ordered,
        rsl.uom_code AS uom ,
        hou.name AS rcv_org_name ,
        rsh.receipt_num AS receipt_num ,
        MIN(frt.receipt_txn_date) AS receipt_date ,
        DECODE(rsl.routing_header_id,
               1, 'Standard Receipt',
               2, 'Inspection Required') AS receipt_routing,
        SUM(rsl.quantity_shipped) AS quantity_shipped ,
        SUM(rsl.quantity_received) AS quantity_received ,
        SUM(NVL(rsl.quantity_delivered, 0)) AS quantity_delivered ,
        SUM(rsl.quantity_received - NVL(rsl.quantity_delivered, 0)) AS quantity_pending_delivery,
        TRUNC(SYSDATE) - MIN(TRUNC(frt.receipt_txn_date)) AS aging_days
FROM filtered_rsl rsl
JOIN rcv_shipment_headers rsh
  ON rsh.shipment_header_id = rsl.shipment_header_id
JOIN po_headers_all poh
  ON poh.po_header_id = rsl.po_header_id
JOIN po_lines_all pol
  ON pol.po_line_id = rsl.po_line_id
JOIN hr_organization_units_f_tl hou
  ON hou.organization_id = rsl.to_organization_id
 AND hou.language = USERENV('LANG')
 AND TRUNC(SYSDATE) BETWEEN hou.effective_start_date AND hou.effective_end_date
JOIN first_receive_txn frt
  ON frt.shipment_line_id = rsl.shipment_line_id
LEFT JOIN egp_system_items_vl esi
  ON esi.inventory_item_id = rsl.item_id
 AND esi.organization_id = rsl.to_organization_id
WHERE ( :P_RECEIPT_DATE_FROM IS NULL
        OR TRUNC(frt.receipt_txn_date) >= :P_RECEIPT_DATE_FROM )
  AND ( :P_RECEIPT_DATE_TO IS NULL
        OR TRUNC(frt.receipt_txn_date) - 1 < :P_RECEIPT_DATE_TO )
  AND ( :P_PO_NUMBER IS NULL
        OR poh.segment1 = :P_PO_NUMBER )
GROUP BY
    poh.segment1,
    pol.line_num,
    esi.item_number,
    NVL(esi.description, pol.item_description),
    pol.quantity,
    rsl.uom_code,
    hou.name,
    rsh.receipt_num,
    rsl.routing_header_id
ORDER BY
    hou.name ASC,
    aging_days DESC,
    poh.segment1 ASC,
    pol.line_num ASC,
    rsh.receipt_num ASC
