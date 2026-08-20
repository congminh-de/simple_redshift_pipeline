select *,
    round((f_score + m_score) / 2.0)::int as fm_score,
    case
        when r_score = 4 and fm_score >= 3 then 'Core'
        when r_score = 4 and fm_score <= 2 then 'Emerging'
        when r_score = 3 and fm_score = 4 then 'Core'
        when r_score = 3 and fm_score in (2,3) then 'Standard'
        when r_score = 3 and fm_score = 1 then 'Emerging'
        when r_score = 2 and fm_score = 4 then 'Win-back'
        when r_score = 2 and fm_score = 3 then 'Standard'
        when r_score = 2 and fm_score <= 2 then 'Dormant'
        when r_score = 1 and fm_score >= 3 then 'Win-back'
        else 'Dormant'
    end as rfm_segment,
    case
        when r_score = 4 and fm_score >= 3 then 'Nurture - Core Value'
        when r_score = 4 and fm_score <= 2 then 'Develop - Emerging'
        when r_score = 3 and fm_score = 4 then 'Nurture - Core Value'
        when r_score = 3 and fm_score in (2,3) then 'Standard - Steady'
        when r_score = 3 and fm_score = 1 then 'Develop - Emerging'
        when r_score = 2 and fm_score = 4 then 'Retain - Win Back Priority'
        when r_score = 2 and fm_score = 3 then 'Standard - Steady'
        when r_score = 2 and fm_score <= 2 then 'Dormant - Low Engagement'
        when r_score = 1 and fm_score >= 3 then 'Retain - Win Back Priority'
        else 'Dormant - Low Engagement'
    end as rfm_segment_desc
from {{ ref('int_customer_rfm') }}