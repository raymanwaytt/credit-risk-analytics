# Metric Definitions

Canonical definitions used by the analytics marts. Use these names in dashboards and risk-committee decks.

## Portfolio risk

| Metric | Definition | Primary model |
|---|---|---|
| **DPD** | Days past due of the oldest unpaid installment relative to as-of date | `fact_loan_balance_daily`, `fact_loans` |
| **DPD 30+ rate** | `% of loans` with DPD > 30 | `portfolio_risk_metrics`, `loan_vintage_analysis` |
| **PAR30** | Outstanding balance on loans with DPD > 30 ÷ total outstanding | same |
| **PAR60 / PAR90** | Same construction at 60 / 90 day thresholds | same |
| **Delinquency bucket** | Current / DPD 1-30 / 31-60 / 61-90 / 90+ | dims + facts |

## Vintage analysis

| Metric | Definition |
|---|---|
| **Vintage month** | `YYYY-MM` of loan disbursement |
| **Months on book (MOB)** | `floor(days_on_book / 30)` |
| **Point-in-time PAR** | PAR at a given MOB for that vintage |
| **Cumulative DPD rate** | Running max of DPD rate across MOB for a vintage |

Use `fact_loan_balance_daily` when you need true calendar-time deterioration rather than a current-snapshot MOB cut.

## Customer / growth

| Metric | Definition | Primary model |
|---|---|---|
| **Cohort month** | Customer acquisition month | `customer_cohort_analysis` |
| **Retention rate** | Share of cohort still active at month N | same |
| **Repeat borrower rate** | Share of cohort with 2+ loans | same |
| **CLV (discounted)** | Historical interest revenue + discounted projected future interest | `customer_lifetime_value` |
| **CAC** | Estimated acquisition cost by channel assumptions in CLV model | same |
| **CLV:CAC** | Discounted CLV ÷ CAC (target > 3) | same |
| **CAC payback (months)** | Months to recover CAC from interest cashflows | same |

## Channel performance

| Metric | Definition |
|---|---|
| **Approval rate** | Approved applications ÷ total applications |
| **Revenue per loan** | Interest revenue ÷ disbursed loans |
| **Channel efficiency score** | Weighted blend of approval rate, (100 − DPD30 rate), repeat rate, and CLV:CAC |

## Credit decisioning

Risk band mapping (from synthetic underwriting model):

| Credit score | Risk band |
|---:|---|
| ≥ 700 | `low` |
| 600–699 | `medium` |
| < 600 | `high` |

Enforced by the generic test `risk_band_accuracy`.

## Data quality statuses

| Status | Meaning |
|---|---|
| `pass` | Zero failures for a DQ check |
| `warn` | 1–10 failures |
| `fail` | > 10 failures |
| `info` | Observability volume metric (not a failure) |
