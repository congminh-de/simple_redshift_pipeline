select *,
    ntile(4) over (order by recency_days desc) as r_score,
    case
        when frequency_txn = 1 then 1
        when frequency_txn = 2 then 2
        when frequency_txn = 3 then 3
        else 4
    end as f_score,
    ntile(4) over (order by monetary_total asc) as m_score
from {{ ref('int_customer_base') }}