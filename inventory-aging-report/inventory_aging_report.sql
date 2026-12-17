WITH
expense_items AS
(
    SELECT esib.organization_id,
           esib.inventory_item_id
    FROM egp_system_items_b esib
    WHERE esib.inventory_asset_flag = 'N'
      AND esib.organization_id IN (:P_ORG_CODE)
      AND (
          'ALL' IN (:P_ITEM_NUMBER || 'ALL')
          OR esib.inventory_item_id IN (:P_ITEM_NUMBER)
      )
),
onhand_qty AS
(
    SELECT organization_id,
           inventory_item_id,
           SUM(CASE WHEN UPPER(subinventory_code) <> 'STAGE'
                    THEN NVL(primary_transaction_quantity, 0) ELSE 0 END) AS current_balance,
           SUM(CASE WHEN UPPER(subinventory_code) = 'STAGE'
                    THEN NVL(primary_transaction_quantity, 0) ELSE 0 END) AS staged_qty
    FROM inv_onhand_quantities_detail
    WHERE owning_type IS NULL
      AND organization_id IN (:P_ORG_CODE)
      AND (
          'ALL' IN (:P_ITEM_NUMBER || 'ALL')
          OR inventory_item_id IN (:P_ITEM_NUMBER)
      )
    GROUP BY organization_id, inventory_item_id
),
reservation_qty AS
(
    SELECT organization_id,
           inventory_item_id,
           SUM(NVL(primary_reservation_quantity, 0)) AS reserved_qty
    FROM inv_reservations
    WHERE organization_id IN (:P_ORG_CODE)
      AND (
          'ALL' IN (:P_ITEM_NUMBER || 'ALL')
          OR inventory_item_id IN (:P_ITEM_NUMBER)
      )
    GROUP BY organization_id, inventory_item_id
),
transfer_qty AS
(
    SELECT source_organization_id AS organization_id,
           inventory_item_id,
           SUM(NVL(shipped_qty, 0) - NVL(received_qty, 0)) AS ship_transfer_qty
    FROM inv_transfer_order_lines
    WHERE status_lookup IN ('SHIPPED', 'PARTIALLY_RECEIVED')
      AND (NVL(shipped_qty, 0) - NVL(received_qty, 0)) > 0
      AND source_organization_id IN (:P_ORG_CODE)
      AND (
          'ALL' IN (:P_ITEM_NUMBER || 'ALL')
          OR inventory_item_id IN (:P_ITEM_NUMBER)
      )
    GROUP BY source_organization_id, inventory_item_id
),
item_population AS
(
    SELECT esi.organization_id,
           esi.inventory_item_id,
           esi.item_number,
           esi.description,
           esi.primary_uom_code,
           esi.organization_code,
           NVL(oh.current_balance, 0) AS current_balance,
           NVL(oh.staged_qty, 0) AS staged_qty,
           NVL(ir.reserved_qty, 0) AS reserved_qty,
           NVL(tol.ship_transfer_qty, 0) AS ship_transfer_qty
    FROM egp_system_items_vl esi
    LEFT JOIN onhand_qty oh
      ON oh.organization_id = esi.organization_id
     AND oh.inventory_item_id = esi.inventory_item_id
    LEFT JOIN reservation_qty ir
      ON ir.organization_id = esi.organization_id
     AND ir.inventory_item_id = esi.inventory_item_id
    LEFT JOIN transfer_qty tol
      ON tol.organization_id = esi.organization_id
     AND tol.inventory_item_id = esi.inventory_item_id
    WHERE esi.inventory_item_flag = 'Y'
      AND esi.organization_id IN (:P_ORG_CODE)
      AND (
          'ALL' IN (:P_ITEM_NUMBER || 'ALL')
          OR esi.inventory_item_id IN (:P_ITEM_NUMBER)
      )
),
item_category AS
(
    SELECT catt1.category_name AS commodity_group,
           catt2.category_name AS commodity_code,
           catt.category_name AS lvl3_category_name,
           eica.organization_id,
           eica.inventory_item_id
    FROM por_item_cat_parent_levels picp
    JOIN egp_item_cat_assignments eica
      ON eica.category_id = picp.purchasing_cat_id
    JOIN egp_categories_b catb
      ON catb.category_id = picp.purchasing_cat_id
    JOIN egp_categories_tl catt
      ON catt.category_id = catb.category_id
     AND catt.language = 'US'
    LEFT JOIN por_browse_categories_b catb1
      ON catb1.category_id = picp.level1_cat_id
    LEFT JOIN por_browse_categories_tl catt1
      ON catt1.category_id = catb1.category_id
     AND catt1.language = 'US'
    LEFT JOIN por_browse_categories_b catb2
      ON catb2.category_id = picp.level2_cat_id
    LEFT JOIN por_browse_categories_tl catt2
      ON catt2.category_id = catb2.category_id
     AND catt2.language = 'US'
    WHERE picp.node_level = 3
      AND picp.type = 'SOURCING'
      AND (
          'ALL' IN (:P_ITEM_NUMBER || 'ALL')
          OR eica.inventory_item_id IN (:P_ITEM_NUMBER)
      )
),
item_cost AS
(
    SELECT iop.organization_id,
           pac.inventory_item_id,
           SUM(pac.unit_cost_average) AS average_cost,
           'PERPETUAL AVERAGE' AS cost_method
    FROM cst_perpavg_cost pac
    JOIN cst_cost_books_b cb
      ON cb.cost_book_id = pac.cost_book_id
     AND cb.cost_book_code = 'REPLACE_WITH_COST_BOOK_CODE'
    JOIN cst_val_unit_details cvud
      ON cvud.val_unit_id = pac.val_unit_id
     AND cvud.cost_book_id = pac.cost_book_id
    JOIN cst_val_unit_combinations cvuc
      ON cvuc.val_unit_combination_id = cvud.val_unit_combination_id
    JOIN inv_org_parameters iop
      ON iop.organization_code = cvuc.inv_org_code
    WHERE pac.cost_end_date > SYSDATE
      AND pac.eff_date <= SYSDATE
      AND iop.organization_id IN (:P_ORG_CODE)
      AND (
          'ALL' IN (:P_ITEM_NUMBER || 'ALL')
          OR pac.inventory_item_id IN (:P_ITEM_NUMBER)
      )
    GROUP BY iop.organization_id, pac.inventory_item_id
)
SELECT ip.item_number AS item,
       ip.description,
       CASE WHEN ei.inventory_item_id IS NOT NULL THEN 'Y' ELSE 'N' END AS expense_item,
       ic.commodity_group,
       ic.commodity_code,
       ip.primary_uom_code AS issue_unit,
       NVL(cost.cost_method, 'PERPETUAL AVERAGE') AS cost_type,
       NVL(ip.current_balance, 0) AS current_balance,
       NVL(ip.staged_qty, 0) AS staged_qty,
       NVL(ip.current_balance, 0) - NVL(ip.reserved_qty, 0) AS qty_available,
       NVL(ip.reserved_qty, 0) AS reserved_qty,
       NVL(ip.ship_transfer_qty, 0) AS ship_transfer_qty,
       NVL(cost.average_cost, 0) AS average_cost,
       NVL(ip.staged_qty, 0) * NVL(cost.average_cost, 0) AS staged_cost,
       NVL(ip.current_balance, 0) * NVL(cost.average_cost, 0) AS extended_cost,
       NVL(ip.ship_transfer_qty, 0) * NVL(cost.average_cost, 0) AS ship_transfer_cost,
       td.last_issue_date,
       td.last_receipt_date,
       ip.organization_code AS storeroom,
       SUM(NVL(ip.current_balance, 0) * NVL(cost.average_cost, 0))
           OVER (PARTITION BY ip.organization_id) AS total_extended_cost
FROM item_population ip
LEFT JOIN expense_items ei
  ON ei.organization_id = ip.organization_id
 AND ei.inventory_item_id = ip.inventory_item_id
LEFT JOIN item_cost cost
  ON cost.organization_id = ip.organization_id
 AND cost.inventory_item_id = ip.inventory_item_id
/* Category assignments may not be held at master organization level.
   Review assignment uniqueness before joining only by item ID. */
LEFT JOIN item_category ic
  ON ic.inventory_item_id = ip.inventory_item_id
OUTER APPLY
(
    SELECT MAX(CASE
                   WHEN txn.primary_quantity < 0
                    AND ttv.transaction_type_name IN
                        ('Movement Request Issue',
                         'Account Alias Issue',
                         'Account Alias Issue Project',
                         'Account Alias Receipt',
                         'Miscellaneous issue',
                         'Work in Process Material Issue',
                         'Cycle Count Adjustment')
                   THEN txn.transaction_date
               END) AS last_issue_date,
           MAX(CASE
                   WHEN txn.primary_quantity > 0
                    AND ttv.transaction_type_name IN
                        ('Purchase Order Receipt',
                         'Transfer Order Interorganization Receipt')
                   THEN txn.transaction_date
               END) AS last_receipt_date
    FROM inv_material_txns txn
    JOIN inv_transaction_types_vl ttv
      ON ttv.transaction_type_id = txn.transaction_type_id
    WHERE txn.organization_id = ip.organization_id
      AND txn.inventory_item_id = ip.inventory_item_id
      AND txn.primary_quantity <> 0
      AND ttv.transaction_type_name IN
          ('Movement Request Issue',
           'Account Alias Issue',
           'Account Alias Issue Project',
           'Account Alias Receipt',
           'Miscellaneous issue',
           'Work in Process Material Issue',
           'Cycle Count Adjustment',
           'Purchase Order Receipt',
           'Transfer Order Interorganization Receipt')
) td
WHERE (
        NVL(:P_INCLUDE_ZERO_BAL, 'Y') = 'Y'
        OR NVL(ip.current_balance, 0) <> 0
        OR NVL(ip.staged_qty, 0) <> 0
        OR NVL(ip.reserved_qty, 0) <> 0
        OR NVL(ip.ship_transfer_qty, 0) <> 0
      )
  AND (
        NVL(:P_INCLUDE_EXPENSE, 'N') = 'Y'
        OR ei.inventory_item_id IS NULL
      )
ORDER BY ip.organization_code, ip.item_number
