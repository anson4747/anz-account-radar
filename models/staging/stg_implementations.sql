-- SYNTHETIC: contract signature to go live
select
    account_id,
    cast(contract_signed_date as date)          as contract_signed_date,
    cast(nullif(cast(go_live_date as varchar), '') as date) as go_live_date,
    implementation_status
from {{ ref('synthetic_implementations') }}
