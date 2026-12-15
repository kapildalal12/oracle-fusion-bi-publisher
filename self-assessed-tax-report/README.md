# Self-Assessed Tax Report | Oracle Fusion BI Publisher

## Overview

This project demonstrates a Self-Assessed Tax Report developed using **Oracle Fusion Cloud BI Publisher**.

The report provides a line-level view of Payables invoice accounting and associated self-assessed tax for reconciliation and audit purposes.

The report uses **Subledger Accounting (XLA)** to retrieve posted accounting entries rather than relying only on calculated tax amounts.

## Technical Approach

### 1. Accounting-Based Reporting

- Uses Oracle Fusion Payables and Subledger Accounting tables.
- Retrieves GL-posted accounting entries.
- Filters transactions by accounting period.
- Handles accounting reversals based on their posting periods.

### 2. Self-Assessed Tax

- Retrieves self-assessed tax associated with invoice distributions.
- Supports different tax regimes without hardcoding country-specific logic.
- Displays tax amounts, regimes and rates.
- Preserves accounting lines without self-assessed tax.

### 3. Report Parameters

The report uses three parameters:

- **Period:** Mandatory accounting period.
- **Supplier:** Optional supplier filter.
- **Invoice:** Optional invoice filter dependent on supplier selection.

When Supplier is set to All, the Invoice list remains empty until a supplier is selected.

**Auto Run is disabled** so users can select the mandatory period before executing the report.

### 4. Report Output

- Line-level accounting information.
- Invoice and supplier details.
- Self-assessed tax information.
- Excel-compatible output.
- Invoice navigation links.

## Validation

The report was tested against two accounting periods:

- **04-18:** Reconciliation difference of zero.
- **08-18:** Reconciliation difference of zero.

A separate reconciliation query compared report tax totals against posted tax accounting.

## Repository Contents

This folder will contain:

- Main BI Publisher data model SQL.
- Parameter List of Values (LOV) queries.
- Tax reconciliation SQL.
- Technical documentation and implementation notes.

## Environment

The implementation was developed and tested in an Oracle Fusion Cloud demonstration environment.

No client-specific information, credentials or environment URLs are included in the published examples.

## Author

**Kapil Dalal**

Oracle Fusion Cloud | BI Publisher | OIC | SQL & PL/SQL | VBCS

**Technical Blog:** [Oracle Tech Insights](https://kapildalaloracleinsights.blogspot.com)
