# Project Commitments Report | Oracle Fusion BI Publisher

## Overview

This project demonstrates a Project Commitments Report using Oracle Fusion Cloud BI Publisher.
The report provides a transaction-level view of project commitments from purchase requisitions, purchase orders and supplier invoices. It supports the review of outstanding commitments, reconciliation, and the investigation of commitments that may need to be resolved during project closure.

## Business Scenario

Project accountants and project managers need to know which commitments are still open on a project before it is closed, and what has been ordered, delivered and invoiced against each commitment line.
The report shows each commitment with its project, task, supplier, source document and PO status, together with the quantities and amounts that are still outstanding for delivery and for invoicing. Each commitment can be traced back to its requisition, purchase order or invoice and compared with Manage Committed Costs in the application.

## Technical Architecture

### Oracle Products
- Oracle Fusion Cloud Project Financial Management (Project Costing)
- Oracle Fusion Purchasing
- Oracle Fusion Payables
- Oracle Enterprise Scheduler
- Oracle BI Publisher

### Key Design Decisions

**1. One row per commitment transaction**
The report is driven from `PJC_COMMITMENT_TXNS`, so each commitment transaction appears once.

**2. Only the project join is mandatory**
Task, project status, project type, expenditure type, transaction source, supplier and purchasing details are left joined. A commitment with a missing attribute is still reported instead of being dropped.

**3. Purchasing documents joined by ID**
PO document status and PO line status are taken from `CMT_HEADER_ID` and `CMT_LINE_ID`, and only for purchase order commitments. Matching by ID avoids picking up a different document with the same number.

**4. Related PO number for supplier invoices**
For supplier invoice commitments, the invoice distribution is traced to its PO distribution and PO header through a scalar subquery, so the lookup cannot multiply commitment rows.

**5. No outstanding-only filter**
The report is also used for reconciliation, so it returns all commitments. Outstanding delivery and outstanding invoice are shown as separate columns; they are different measures and are not added together.

**6. Three cost views**
Project functional, accounting and transaction currency raw cost are returned side by side, so the output can be compared with either currency view in the application.

**7. No implementation-specific hard coding**
The SQL does not depend on a calendar, project DFF or account segment.

## Report Parameters

All five parameters are optional, multi-select menus with Can Select All enabled and NULL passed for All.

| Parameter | List of Values | Label shown / Value passed |
|---|---|---|
| P_PROJECT_NUMBER | PROJECT_LOV | Project number / PROJECT_ID |
| P_PROJECT_STATUS | PROJECT_STATUS_LOV | Status name / status code |
| P_TRANSACTION_SOURCE | TRANSACTION_SOURCE_LOV | Transaction source / TRANSACTION_SOURCE_ID |
| P_COMMITMENT_TYPE | COMMITMENT_TYPE_LOV | Internal or External / commitment type code |
| P_SUPPLIER | SUPPLIER_LOV | Supplier name / VENDOR_ID |

### Parameter Behaviour

Each list reads from `PJC_COMMITMENT_TXNS`, so users only see projects, statuses, sources, types and suppliers that have commitments. The lists are independent of each other.
The main SQL applies each parameter as `COALESCE(NULL, :P_x) IS NULL OR column IN (:P_x)`, so a blank selection returns all commitments and multiple selections work without changing the SQL.

## Report Output

The SQL provides:
- Project number, name, status and type, with task number and task name
- Commitment ID, commitment type, commitment line type and commitment number
- PO number, PO document status and PO line status
- Commitment line number, distribution number and distribution ID
- Transaction source, expenditure type, description, supplier, requestor, buyer and approval status
- Project functional, accounting and transaction currency raw cost
- Unit of measure, unit price and total commitment quantity
- Ordered, cancelled, delivered, invoiced, outstanding delivery, outstanding invoice and overbilled quantities and amounts
- Commitment creation, approval, promised and need-by dates, and record creation and last update dates

## SQL Files
- `project_commitments_report.sql`: Main commitment transaction query.
- `project_lov.sql`: Project selection values.
- `project_status_lov.sql`: Project status selection values.
- `transaction_source_lov.sql`: Transaction source selection values.
- `commitment_type_lov.sql`: Commitment type selection values.
- `supplier_lov.sql`: Supplier selection values.

## Implementation Notes

### Refreshing Commitment Data
Run the seeded scheduled process **Update Project Performance Data Without Producing Report** with Summarize Commitment Transactions set to Yes before running the report, so the report reads updated commitment information.

### Commitment Line Types
Requisition, purchase order, supplier invoice and external commitment line types are decoded to descriptive names. Other line type codes are shown as stored. Review the decode against the line types used in the target environment.

### PO Status and Outstanding Amounts
PO document and line status are populated only for purchase order commitments. A PO can be closed for receiving while its invoice side is still open, so review the status together with the outstanding delivery and outstanding invoice columns.

### Number Formatting
Some stored quantities and amounts can carry small residual decimals. The SQL returns values as stored; apply number formatting in the report layout.

### Access Requirements
The SQL requires appropriate BI Publisher reporting access to Oracle Fusion Project Costing, Project Foundation, Purchasing, Payables and Supplier objects.

## Repository Structure
```
oracle-fusion-bi-publisher/
|
|-- project-commitments-report/
|   |-- README.md
|   |-- project_commitments_report.sql
|   |-- project_lov.sql
|   |-- project_status_lov.sql
|   |-- transaction_source_lov.sql
|   |-- commitment_type_lov.sql
|   |-- supplier_lov.sql
```

## Environment

The SQL uses Oracle Fusion Cloud Project Costing, Purchasing and Payables reporting objects. Commitment line types, transaction sources and project setups may differ between environments.

## Author

**Kapil Dalal**

Oracle Fusion Cloud | BI Publisher | OIC | SQL & PL/SQL | VBCS

**Technical Blog:** [Oracle Tech Insights](https://kapildalaloracleinsights.blogspot.com)
