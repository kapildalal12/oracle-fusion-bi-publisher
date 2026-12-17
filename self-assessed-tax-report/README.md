# Self-Assessed Tax Report | Oracle Fusion BI Publisher

## Overview

This project demonstrates a Self-Assessed Tax Report developed using Oracle Fusion Cloud BI Publisher.

The SQL provides a line-level view of Payables invoice accounting and associated self-assessed tax for reconciliation, review, and audit purposes. It uses Subledger Accounting (XLA) to identify finalized accounting entries transferred to the General Ledger, rather than reporting every calculated tax record.

The solution was developed and validated in an Oracle Fusion Cloud demonstration environment.

## Business Scenario

Self-assessed tax applies when an organization accounts for tax rather than relying entirely on tax charged by its supplier. Examples include US use tax and reverse-charge VAT.

The requirement is to identify relevant Payables accounting lines, associate self-assessed tax with invoice distributions, and reconcile the reported tax amounts. The SQL uses tax regime and rate details without hardcoding separate country-specific rules.

## Technical Architecture

### Oracle Products

- Oracle Fusion Cloud Financials
- Oracle Payables
- Oracle Subledger Accounting (XLA)
- Oracle Fusion Tax
- Oracle BI Publisher

### Key Design Decisions

**1. Accounting-based reporting**

The query starts from finalized XLA entries transferred to the General Ledger and filters them by accounting period.

**2. Distribution-level tax association**

Self-assessed tax amounts are associated with the relevant Payables invoice distributions before results are aggregated for reporting.

**3. Reversal handling**

The query accounts for reversal relationships within the selected accounting period. Cross-period activity remains subject to the selected period's accounting scope.

**4. Preserving accounting lines**

Relevant accounting lines are retained even when no self-assessed tax is associated with them.

**5. Tax details**

Tax amounts and available regime/rate details are displayed without separate SQL logic for individual jurisdictions.

## Report Parameters

The SQL uses three parameters:

| Parameter | Purpose | Required |
|-----------|---------|----------|
| `P_PERIOD` | Accounting period | Yes |
| `P_VENDOR` | Supplier filter | No |
| `P_INVOICE_ID` | Invoice filter | No |

### Parameter Dependencies

The invoice LOV uses the selected supplier (`P_VENDOR`) to filter invoices. Selecting an individual invoice therefore depends on the supplier selection.

## Report Output

The main query returns:

- Accounting date
- Supplier number and name
- Invoice number, transaction type, line number, and line type
- Invoice line amount and charge account
- Item description, purchasing category, and purchase order references where available
- Self-assessed tax amount and tax regime/rate details
- Invoice navigation link

## Validation Approach

The included `tax_reconciliation.sql` compares tax from the reporting logic with the relevant source tax amounts for a selected accounting period.

## SQL Files

- `self_assessed_tax_report.sql`: Main query for Payables accounting lines and associated self-assessed tax.
- `period_lov.sql`: Accounting period values.
- `supplier_lov.sql`: Supplier values for invoices in scope.
- `invoice_lov.sql`: Invoice values filtered by the selected supplier.
- `tax_reconciliation.sql`: Period-based comparison of source and reported tax.

## Implementation Notes

### Chart of Accounts

The charge account in the SQL concatenates six account segments. Adjust the expression if the target environment uses a different Chart of Accounts structure.

### Parameter LOVs

The invoice LOV filters directly by supplier without repeating the XLA accounting joins. This keeps the parameter query separate from the heavier reporting logic.

### Access Requirements

The queries require appropriate access to Oracle Fusion Financials reporting tables and views.

### Reporting Scope

This is an accounting-based self-assessed tax report. It does not replace statutory tax reporting or country-specific compliance processes.

## Repository Structure

```text
oracle-fusion-bi-publisher/
|
|-- self-assessed-tax-report/
|   |-- README.md
|   |-- self_assessed_tax_report.sql
|   |-- period_lov.sql
|   |-- supplier_lov.sql
|   |-- invoice_lov.sql
|   |-- tax_reconciliation.sql
```

## Environment

The report was developed and validated in an Oracle Fusion Cloud demonstration environment. The SQL may need configuration-specific adjustments, particularly for the Chart of Accounts and reporting access.

## Author

**Kapil Dalal**

Oracle Fusion Cloud | BI Publisher | OIC | SQL & PL/SQL | VBCS

**Technical Blog:** [Oracle Tech Insights](https://kapildalaloracleinsights.blogspot.com)
