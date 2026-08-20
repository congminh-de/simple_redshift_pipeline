-- DIM — vào PBI. Grain 1 row/customerid, FK customerid nối fct_banking_transactions.
select
    customerid, first_txn_date, last_txn_date, recency_days, active_span_days,
    frequency_txn, is_repeat_customer, avg_txn_value,
    monetary_amount, monetary_fees, monetary_total,
    n_distinct_products, n_distinct_channels, n_distinct_branch_cities,
    primary_channel, primary_branch_city,
    r_score, f_score, m_score, fm_score, rfm_segment, rfm_segment_desc,
    loan_payment_txn, late_payment_txn, late_payment_rate,
    customerscore, credit_score_band, risk_tier,
    monthlyincome, customersegment
from {{ ref('int_customer_risk') }}