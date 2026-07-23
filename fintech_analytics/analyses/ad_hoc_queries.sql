-- Ad hoc analytical queries for portfolio demos and risk reviews.
-- Compile with: dbt compile --select ad_hoc_queries
-- Tip: keep one statement active; comment/uncomment blocks as needed.

-- Current PAR snapshot by risk band
select
    risk_band,
    count(*) as loans,
    round(sum(outstanding_balance), 2) as outstanding_balance,
    round(
        sum(case when is_dpd_30_plus = 1 then outstanding_balance else 0 end) * 100.0
        / nullif(sum(outstanding_balance), 0),
        2
    ) as par_30
from {{ ref('fact_loans') }}
group by risk_band
order by par_30 desc

/*
-- Vintage deterioration at MOB 3 / 6 / 12
select
    vintage_month,
    months_on_book,
    total_loans,
    par_30,
    par_60,
    par_90
from {{ ref('loan_vintage_analysis') }}
where months_on_book in (3, 6, 12)
order by vintage_month, months_on_book
*/

/*
-- DQ scorecard
select *
from {{ ref('dq_metric_summary') }}
order by
    case dq_status
        when 'fail' then 1
        when 'warn' then 2
        when 'pass' then 3
        else 4
    end,
    dq_domain,
    metric_name
*/
