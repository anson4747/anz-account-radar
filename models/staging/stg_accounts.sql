-- SYNTHETIC: fictional ANZ customer accounts
select
    account_id,
    account_name,
    segment,
    state,
    size_band,
    cast(active_clients as integer)        as active_clients,
    csm_owner,
    ae_owner,
    cast(contract_signed_date as date)     as contract_signed_date,
    cast(renewal_date as date)             as renewal_date
from {{ ref('synthetic_accounts') }}
