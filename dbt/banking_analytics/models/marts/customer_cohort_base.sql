select
    customerid,
    transactiondate,
    date_trunc('quarter', min(transactiondate) over (partition by customerid)) as cohort_quarter,
    date_trunc('quarter', transactiondate) as txn_quarter
from {{ ref('stg_banking_transactions') }}