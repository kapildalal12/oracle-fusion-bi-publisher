SELECT DISTINCT
       itm.item_number,
       itm.inventory_item_id
FROM   egp_system_items_b itm
WHERE  itm.organization_id IN (:P_ORG_CODE)
ORDER BY itm.item_number ASC
