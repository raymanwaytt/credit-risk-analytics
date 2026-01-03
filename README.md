## Credit Risk Analytics Platform (Fintech Simulation) 🚧

> **Status:** Analytics complete. Dashboards in progress.

This project simulates a **production-grade fintech credit analytics stack**, focused on how lending businesses actually evaluate **risk, performance, and customer value**.

The heavy lifting — modeling, analytics, and metrics — is already done.
What remains is visualization and presentation.

---

## What’s Already Built ✅

### 1. Vintage Analysis 👑

Track loan performance **by origination cohort over time** — the gold standard in credit analytics.

* Month-by-month cohort performance after origination
* PAR30 / PAR60 / PAR90 deterioration curves
* Apples-to-apples comparison:

  * e.g. **Q1 2023 vs Q3 2024 loans at the same age**
* Identifies underwriting drift and macro effects

> This alone separates serious credit analysts from dashboard-only analysts.

---

### 2. Cohort Analysis 👥

Customer behavior analysis across acquisition cohorts.

* Retention curves by acquisition month
* Repeat borrowing rates:

  * % taking 2nd, 3rd, 4th loan
* Lifetime loan volume by cohort

Used to answer:

* Are newer customers worse or better than older ones?
* Is growth coming from churn or loyalty?

---

### 3. Portfolio Risk Metrics ⚠️

Comprehensive portfolio-level risk monitoring.

* PAR30 / PAR60 / PAR90 across:

  * risk bands
  * channels
  * loan size buckets
* Concentration risk:

  * exposure to top 10 customers
* Segment-level risk decomposition

Built to mirror what **risk committees actually review**.

---

### 4. Customer Lifetime Value (CLV) 💰

End-to-end customer economics.

* Historical + projected future revenue
* CAC and CLV:CAC ratios
* Payback periods
* Profitability segmentation

Links **growth, risk, and finance** into one view.

---

### 5. Channel Performance 📊

Full funnel and unit economics by acquisition channel.

* Funnel:

  * applications → approvals → disbursements
* Unit economics:

  * revenue per loan
  * CAC
  * LTV
* Channel efficiency scoring

Designed to answer:

> “Which channels scale profitably — and which just grow volume?”

---

## Architecture Overview

```
Postgres (OLTP-style source data)
        ↓
Bronze (raw, append-only)
        ↓
Silver (cleaned, standardized)
        ↓
Intermediate (ephemeral dbt models)
        ↓
Gold (facts & dimensions)
        ↓
Analytics layer (risk, cohorts, CLV, vintages)
        ↓
BI dashboards (in progress)
```

---

## Tooling

* **PostgreSQL** – source + analytics warehouse
* **dbt** – transformations, tests, and data modeling
* **Power BI** – dashboards *(in progress)*

dbt is used as an **analytics engineering framework**, not just a SQL runner.

---

## What’s Still in Progress 🚧

* Power BI dashboards for:

  * portfolio health
  * risk trends
  * growth & unit economics
* Final polish and documentation
* Visual diagrams

The analytics layer is stable; remaining work is presentation.

---

## Why This Project Exists

To demonstrate:

* Real-world **credit analytics**, not toy KPIs
* Strong data modeling and testing discipline
* Business-first metrics used in fintech risk, growth, and finance teams

This is not a “learn SQL” project.
It’s a **how fintech analytics actually works** project.