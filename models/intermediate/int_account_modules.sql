-- Current ARR by module per account (used for white space: what they do not have yet)
select
    account_id,
    module,
    sum(arr_change_aud) as module_arr_aud
from {{ ref('stg_subscription_events') }}
group by 1, 2
