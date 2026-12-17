# Inventory Aging Report | Oracle Fusion BI Publisher

## Overview

This project demonstrates an Inventory Aging Report using Oracle Fusion Cloud BI Publisher.

The report provides an item- and storeroom-level view of inventory quantities, cost, and last issue and receipt dates. It supports the review of stock availability, slow-moving items, excess stock, and potentially obsolete inventory.

## Business Scenario

Inventory teams need to review stock held across different storerooms, including quantities on hand, reserved, staged, and shipped but not yet received. They also need to see the value of that stock and when each item was last issued or received.

The report combines these details in one item-and-organization view. Last movement dates help users assess inventory activity; the SQL does not calculate receipt-layer age or predefined aging buckets.

## Technical Architecture

### Oracle Products

- Oracle Fusion Cloud Supply Chain Management
- Oracle Inventory Management
- Oracle Cost Management
- Oracle BI Publisher

### Key Design Decisions

**1. Item and storeroom-level reporting**

Inventory quantities are summarized by item and inventory organization. The organization code is displayed as the storeroom.

**2. On-hand and staged quantities**

On-hand quantity outside the `STAGE` subinventory is shown as current balance. Quantity in `STAGE` is shown separately. On-hand records with an owning type are excluded.

**3. Available and reserved quantities**

Reservations are aggregated by item and organization. Available quantity is calculated as current balance less reserved quantity.

**4. Shipped transfer quantity**

The report includes positive shipped-but-not-received quantities for transfer-order lines in shipped or partially received status, attributed to the source organization.

**5. Expense item classification**

An item is identified as an expense item when its `inventory_asset_flag` is `N` in the reporting organization. A parameter controls whether expense items are included.

**6. Purchasing category information**

Purchasing category information is joined by item to support setups where category assignments are maintained at the master organization while stock is held in child organizations.

**7. Inventory costing**

Perpetual average cost components are summed to provide one cost figure per item and organization, including applicable cost elements and valuation units. The resulting figure is used to calculate current, staged, and shipped transfer values. The report also provides total extended cost by organization.

**8. Last issue and receipt dates**

The latest qualifying issue and receipt dates are obtained from inventory material transactions based on transaction type and quantity direction.

## Report Parameters

The report uses four parameters.

| Parameter | Purpose |
|-----------|---------|
| `P_ORG_CODE` | Inventory organization selection |
| `P_ITEM_NUMBER` | Item selection, including All |
| `P_INCLUDE_ZERO_BAL` | Include or exclude items with zero relevant quantity balances |
| `P_INCLUDE_EXPENSE` | Include or exclude expense items |

### Parameter Dependencies

The Item Number LOV depends on the selected inventory organization.

The Organization LOV returns the inventory organization code as the display value and the organization ID as the return value. The Item Number LOV then retrieves inventory items from the selected organization IDs, including only inventory items that are enabled or have no enabled-flag value.

When multiple organizations are selected, the Item Number LOV returns distinct item numbers and IDs across those organizations.

## Report Output

The SQL provides:

- Item number, description, storeroom, and issue unit
- Expense item indicator and purchasing category details
- Current balance, staged quantity, reserved quantity, and available quantity
- Shipped transfer quantity
- Consolidated cost figure and extended, staged, and transfer costs
- Last issue date and last receipt date
- Total extended cost by storeroom

## SQL Files

- `inventory_aging_report.sql`: Main inventory quantity, cost, and last movement query.
- `organization_lov.sql`: Inventory organization selection values.
- `item_lov.sql`: Item selection values filtered by the selected organization IDs.

## Implementation Notes

### Category Assignment

The category lookup is item-based because categories may be maintained at the master organization level. If categories are maintained separately by inventory organization, adapt the category lookup and join. Multiple category assignments for one item can duplicate report quantities and values, so check uniqueness for the target setup.

### Costing

The query consolidates cost components at item and organization level. Where valuation units require separate reporting or weighted costing, review the aggregation. Use the cost book appropriate to the environment.

### Subinventory and Transaction Setup

`STAGE` is treated separately from other on-hand inventory. Review this classification and the qualifying issue and receipt transaction types against the target setup.

### Access Requirements

The SQL requires appropriate BI Publisher reporting access to Oracle Fusion Inventory, Item, Purchasing Category, and Cost Management objects.

## Repository Structure

```text
oracle-fusion-bi-publisher/
|
|-- inventory-aging-report/
|   |-- README.md
|   |-- inventory_aging_report.sql
|   |-- organization_lov.sql
|   |-- item_lov.sql
```

## Environment

The SQL uses Oracle Fusion Cloud Inventory and Cost Management reporting objects. Organization, category, cost-book, subinventory, and transaction-type configurations may differ between environments.

## Author

**Kapil Dalal**

Oracle Fusion Cloud | BI Publisher | OIC | SQL & PL/SQL | VBCS

**Technical Blog:** [Oracle Tech Insights](https://kapildalaloracleinsights.blogspot.com)
