# Self-Assessed Tax Report | Oracle Fusion BI Publisher

## Overview

This project demonstrates a Self-Assessed Tax Report developed
using Oracle Fusion Cloud BI Publisher.

The report provides a line-level view of Payables invoice
accounting and associated self-assessed tax for reconciliation,
review and audit purposes.

Rather than relying only on calculated tax amounts, the report
uses Subledger Accounting (XLA) to identify accounting entries
that have been posted to the General Ledger.

The implementation was developed and validated in an Oracle
Fusion Cloud demonstration environment.

## Business Scenario

Self-assessed tax arises when an organization is responsible
for accounting for tax rather than relying entirely on tax
charged by the supplier.

Examples include:

- US use tax
- UK reverse-charge VAT
- EU reverse-charge VAT

The reporting requirement is to identify the relevant Payables
accounting lines, associate applicable self-assessed tax and
support reconciliation against posted accounting.

The report is designed to work across different tax regimes
without hardcoding country-specific tax logic.

## Technical Architecture

### Oracle Products

- Oracle Fusion Cloud Financials
- Oracle Payables
- Oracle Subledger Accounting (XLA)
- Oracle Fusion Tax
- Oracle BI Publisher

### Reporting Components

- BI Publisher Data Model
- SQL Dataset
- Parameter Lists of Values (LOVs)
- Report Parameters
- Excel-compatible report output
- Tax Reconciliation SQL

## Data Model

**Dataset Name:** SelfAssessedTax_DS

The main SQL retrieves Payables accounting information using
Oracle Fusion Subledger Accounting and related transaction
tables.

### Key Design Decisions

**1. Accounting-based reporting**

The report uses XLA accounting entries as its driving source.

This ensures the report focuses on accounting entries posted
to the General Ledger rather than all calculated tax records.

**2. Accounting period filtering**

Transactions are selected using the accounting period.

The report uses a mandatory period parameter.

**3. Distribution-level tax association**

Self-assessed tax is associated with the relevant Payables
invoice distributions.

This helps preserve the relationship between invoice
accounting and tax information.

**4. Reversal handling**

Reversals are handled with accounting-period awareness.

A reversal is netted against its original entry when both
are posted in the same accounting period.

Cross-period corrections remain visible in their respective
accounting periods.

**5. Preserving accounting lines**

The report retains relevant accounting lines even when
self-assessed tax is not present.

This supports review of the complete reporting population
rather than only tax-bearing lines.

**6. Jurisdiction-independent reporting**

Tax information is displayed using generic tax amount
and tax detail fields.

The report does not require separate SQL logic for each
tax jurisdiction.

## Report Parameters

The report contains three parameters.

| Parameter | Purpose | Required |
|-----------|---------|----------|
| P_PERIOD | Accounting period | Yes |
| P_VENDOR | Supplier filter | No |
| P_INVOICE_ID | Invoice filter | No |

### Parameter Dependencies

The Invoice LOV depends on the selected supplier.

When Supplier is set to All, the Invoice LOV returns no
invoice values.

A supplier must be selected before an individual invoice
can be chosen.

### Report Execution

Auto Run is disabled.

The report waits for users to select the mandatory accounting
period and explicitly execute the report.

This avoids automatically running the report before the
required parameters have been provided.

## Report Output

The report provides:

- Accounting date and period information
- Supplier information
- Invoice details
- Accounting line information
- Charge account
- Self-assessed tax amount
- Tax regime and rate details
- Invoice navigation links

The output supports Excel-based review and reconciliation.

## Validation Approach

The report was validated using a separate tax reconciliation
query.

The reconciliation compares tax reported by the BI Publisher
dataset against the relevant posted tax accounting.

### Validation Results

| Accounting Period | Reconciliation Difference |
|-------------------|---------------------------|
| 04-18 | 0 |
| 08-18 | 0 |

Both tested periods returned a zero reconciliation difference.

These results relate to the demonstration environment and
the specific accounting periods tested.

They should not be interpreted as universal validation
across every Fusion environment.

### Additional Validation

The implementation was also reviewed for:

- Accounting period filtering
- Supplier and invoice parameter behavior
- Reversal handling
- Duplicate accounting rows
- Distribution-level tax association
- Preservation of accounting lines
- Tax rate and amount consistency

## SQL Components

The project is organized around the following components.

### 1. Main Data Model SQL

File: `self_assessed_tax_report.sql`

Contains the main BI Publisher dataset query.

### 2. Parameter LOV Queries

Planned files:

- `period_lov.sql`
- `supplier_lov.sql`
- `invoice_lov.sql`

These queries support the report parameters and their
dependencies.

### 3. Tax Reconciliation SQL

Planned file:

`tax_reconciliation.sql`

Used to compare report tax amounts against posted tax
accounting for selected periods.

## Implementation Notes

### Chart of Accounts

The charge account concatenation may require adjustment
depending on the target Fusion environment's chart of
accounts configuration.

### Access Requirements

The SQL requires appropriate access to Oracle Fusion
Financials reporting tables and views.

### Performance Considerations

Parameter LOV queries should remain lightweight.

During development, including XLA accounting tables inside
the Invoice LOV caused poor response times when supplier
filtering was applied.

The Invoice LOV was simplified to use supplier filtering
without repeating the accounting joins.

This improved parameter responsiveness.

### Tax Reporting Scope

The report is designed for accounting-based self-assessed
tax reporting.

It is not intended to replace statutory tax reporting or
country-specific tax compliance processes.

## Repository Structure

```text
oracle-fusion-bi-publisher/
|
|-- self-assessed-tax-report/
|   |
|   |-- README.md
|   |
|   |-- self_assessed_tax_report.sql
|   |
|   |-- period_lov.sql
|   |
|   |-- supplier_lov.sql
|   |
|   |-- invoice_lov.sql
|   |
|   |-- tax_reconciliation.sql
```

Note: SQL filenames describe the intended project structure.
Files should only be published after the required review
and authorization.

## Environment and Publication

The original implementation was developed and tested in an
Oracle Fusion Cloud demonstration environment.

Any publicly shared implementation must be reviewed to
exclude:

- Client-specific information
- Confidential business logic
- Credentials and access tokens
- Internal environment URLs
- Proprietary code or configuration
- Information restricted by organizational policies

Only code authorized for public distribution should be
published in this repository.

## Future Enhancements

Possible future improvements include:

- Additional accounting-period validation
- Expanded tax reconciliation scenarios
- Performance benchmarking
- Additional parameter examples
- Further BI Publisher reporting patterns

## Author

**Kapil Dalal**

Oracle Fusion Cloud | BI Publisher | OIC | SQL & PL/SQL | VBCS

**Technical Blog:**
[Oracle Tech Insights](https://kapildalaloracleinsights.blogspot.com)
