with calc_snapshot as (
    select max(transactiondate) as snapshot_date
    from {{ ref('stg_banking_transactions') }}
),

loan_payments as (
    select
        customerid,
        count(*) as loan_payment_txn,
        sum(case when latepaymentamount > 0 then 1 else 0 end) as late_payment_txn
    from {{ ref('stg_banking_transactions') }}
    where transactiontype = 'Loan Payment'
    group by customerid
),

latest_score as (
    select customerid, customerscore, monthlyincome, customersegment
    from (
        select 
            customerid, 
            customerscore, 
            monthlyincome, 
            customersegment,
            row_number() over (partition by customerid order by transactiondate desc) as rn
        from {{ ref('stg_banking_transactions') }}
    ) x
    where rn = 1
),

channel_rank as (
    select customerid, channel as primary_channel
    from (
        select 
            customerid, 
            channel,
            row_number() over (partition by customerid order by count(*) desc) as rn
        from {{ ref('stg_banking_transactions') }}
        group by customerid, channel
    ) x
    where rn = 1
),

branch_rank as (
    select customerid, branchcity as primary_branch_city
    from (
        select 
            customerid, 
            branchcity,
            row_number() over (partition by customerid order by count(*) desc) as rn
        from {{ ref('stg_banking_transactions') }}
        group by customerid, branchcity
    ) x
    where rn = 1
)

select
    b.customerid,
    min(b.transactiondate) as first_txn_date,
    max(b.transactiondate) as last_txn_date,
    (select snapshot_date from calc_snapshot) - max(b.transactiondate) as recency_days,
    max(b.transactiondate) - min(b.transactiondate) as active_span_days,
    count(*) as frequency_txn,
    sum(b.amount) as monetary_amount,
    sum(b.creditcardfees + b.insurancefees + b.latepaymentamount) as monetary_fees,
    sum(b.amount + b.creditcardfees + b.insurancefees + b.latepaymentamount) as monetary_total,
    round(sum(b.amount) / count(*), 2) as avg_txn_value,
    count(distinct b.productcategory) as n_distinct_products,
    count(distinct b.channel) as n_distinct_channels,
    count(distinct b.branchcity) as n_distinct_branch_cities,
    cr.primary_channel,
    br.primary_branch_city,
    (count(*) > 1) as is_repeat_customer,
    coalesce(lp.loan_payment_txn, 0) as loan_payment_txn,
    coalesce(lp.late_payment_txn, 0) as late_payment_txn,
    case 
        when coalesce(lp.loan_payment_txn, 0) > 0 
        then round(lp.late_payment_txn::numeric / lp.loan_payment_txn, 4) 
        else null 
    end as late_payment_rate,
    ls.customerscore,
    ls.monthlyincome,
    ls.customersegment
from {{ ref('stg_banking_transactions') }} b
join latest_score ls on ls.customerid = b.customerid
join channel_rank cr on cr.customerid = b.customerid
join branch_rank br on br.customerid = b.customerid
left join loan_payments lp on lp.customerid = b.customerid
group by 
    b.customerid,
    lp.loan_payment_txn,
    lp.late_payment_txn,
    ls.customerscore,
    ls.monthlyincome,
    ls.customersegment,
    cr.primary_channel,
    br.primary_branch_city