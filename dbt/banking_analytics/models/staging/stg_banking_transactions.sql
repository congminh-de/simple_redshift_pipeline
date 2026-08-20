{{ config(
    materialized = 'view',
    bind = false
) }}

select
    transactionid,
    customerid,
    transactiondate::date as transactiondate,   
    transactiontype,
    channel,
    branchcity,
    productcategory,
    productsubcategory,
    branchlat,
    branchlong,
    currency,
    amount::decimal(18,6) as amount,
    creditcardfees::decimal(18,6) as creditcardfees,
    insurancefees::decimal(18,6) as insurancefees,
    latepaymentamount::decimal(18,6) as latepaymentamount,
    customerscore,
    monthlyincome::decimal(18,6) as monthlyincome,
    customersegment,
    recommendedoffer
from {{ source('raw_data', 'banking_transactions') }}