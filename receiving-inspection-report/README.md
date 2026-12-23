# Receiving Inspection Report | Oracle Fusion BI Publisher

## Overview

This project demonstrates a Receiving Inspection Report using Oracle Fusion Cloud BI Publisher.
The report lists purchase order receipt lines where the quantity received is greater than the quantity delivered. It shows the quantity still pending delivery from receiving or inspection and how many days it has been waiting since it was received.

## Business Scenario

When goods are received against a purchase order, they are not available for use until they are delivered to their final destination. With an inspection-required routing, goods are also held until they are inspected.
Receiving and warehouse teams need to see what is still sitting in receiving or inspection, for which purchase order and receipt, and for how long. The report shows these lines by receiving organization, with the oldest pending receipts first, so delays can be followed up.

## Technical Architecture

### Oracle Products
- Oracle Fusion Cloud Supply Chain Management
- Oracle Fusion Receiving
- Oracle Fusion Purchasing
- Oracle BI Publisher

### Key Design Decisions

**1. Pending lines filtered first**
Receipt shipment lines are filtered to purchase order lines in the selected receiving organizations where quantity received less quantity delivered is greater than zero. The remaining joins and aggregation work only on that reduced set.

**2. Standard and inspection routings**
Only Standard Receipt (routing 1) and Inspection Required (routing 2) lines are included. Direct delivery lines are not included.

**3. Receipt date from the first RECEIVE transaction**
The receipt date is the earliest `RECEIVE` transaction for the shipment line. Aging days are calculated from that date to the current date.

**4. One row per PO line and receipt**
Quantities are summed by PO number, PO line, item, receiving organization, receipt number and routing.

**5. Item details from the receiving organization**
Item number and description are taken from the receiving organization. When no item record is found, the PO line item description is shown.

## Report Parameters

The report uses four parameters.

| Parameter | Purpose |
|---|---|
| P_RCV_ORG_ID | Receiving organization selection |
| P_RECEIPT_DATE_FROM | Optional start of the receipt date range |
| P_RECEIPT_DATE_TO | Optional end of the receipt date range |
| P_PO_NUMBER | Optional purchase order number |

### Parameter Behaviour

The Receiving Organization LOV returns the organization code as the display value and the organization ID as the return value. It excludes the master organization.
The receiving organization is applied with `IN (:P_RCV_ORG_ID)`, so a value must be selected. The receipt date range is inclusive of both dates. The PO number is matched exactly.

## Report Output

The SQL provides:
- PO number, PO line, item number and item description
- Quantity ordered and unit of measure
- Receiving organization name, receipt number, receipt date and receipt routing
- Quantity shipped, received, delivered and pending delivery
- Aging in days since the receipt date

Rows are ordered by receiving organization, then by aging days with the oldest first.

## SQL Files
- `receiving_inspection_report.sql`: Main pending receipt and aging query.
- `receiving_org_lov.sql`: Receiving organization selection values.

## Implementation Notes

### Receipt Routing
Routing IDs 1 and 2 are used for Standard Receipt and Inspection Required. Review these against the receiving setup in the target environment.

### Organization Name
The organization name is joined using the session language and the current effective date. A receiving organization without a matching name record for that language and date is not returned.

### Aggregation
If one receipt has more than one shipment line for the same PO line, their quantities are added together and the earliest receipt date is used for aging.

### Access Requirements
The SQL requires appropriate BI Publisher reporting access to Oracle Fusion Receiving, Purchasing, Item and Organization objects.

## Repository Structure
```
oracle-fusion-bi-publisher/
|
|-- receiving-inspection-report/
|   |-- README.md
|   |-- receiving_inspection_report.sql
|   |-- receiving_org_lov.sql
```

## Environment

The SQL uses Oracle Fusion Cloud Receiving, Purchasing and Item reporting objects. Receiving routings, organization setup and language settings may differ between environments.

## Author

**Kapil Dalal**

Oracle Fusion Cloud | BI Publisher | OIC | SQL & PL/SQL | VBCS

**Technical Blog:** [Oracle Tech Insights](https://kapildalaloracleinsights.blogspot.com)
