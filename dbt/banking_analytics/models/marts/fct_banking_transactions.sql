select *
from {{ ref('stg_banking_transactions') }}