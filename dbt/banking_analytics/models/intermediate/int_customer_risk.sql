select *,
    case
        when customerscore < 580 then 'Poor'
        when customerscore < 670 then 'Fair'
        when customerscore < 740 then 'Good'
        when customerscore < 800 then 'Very Good'
        else 'Exceptional'
    end as credit_score_band,
    case
        when customerscore < 580 or coalesce(late_payment_rate, 0) > 0.20 then 'High Risk'
        when customerscore < 670 or coalesce(late_payment_rate, 0) > 0.00 then 'Medium Risk'
        else 'Low Risk'
    end as risk_tier
from {{ ref('int_customer_rfm_segment') }}