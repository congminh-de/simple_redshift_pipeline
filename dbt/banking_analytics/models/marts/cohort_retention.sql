with cohort_size as (
    select cohort_quarter, count(distinct customerid) as cohort_customers
    from {{ ref('customer_cohort_base') }}
    where cohort_quarter = txn_quarter
    group by cohort_quarter
),
activity as (
    select
        cohort_quarter,
        txn_quarter,
        (extract(year from txn_quarter) - extract(year from cohort_quarter)) * 4
          + (extract(quarter from txn_quarter) - extract(quarter from cohort_quarter)) as period_number,
        count(distinct customerid) as active_customers
    from {{ ref('customer_cohort_base') }}
    group by cohort_quarter, txn_quarter
)
select
    a.cohort_quarter,
    a.period_number,
    a.active_customers,
    c.cohort_customers,
    round(a.active_customers::numeric / c.cohort_customers, 4) as retention_rate
from activity a
join cohort_size c on c.cohort_quarter = a.cohort_quarter
order by a.cohort_quarter, a.period_number