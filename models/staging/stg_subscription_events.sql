-- SYNTHETIC: every ARR movement (new, expansion, contraction, churn) by module
select
    event_id,
    account_id,
    module,
    event_type,
    cast(effective_month as date)          as effective_month,
    cast(arr_change_aud as decimal(18, 2)) as arr_change_aud
from {{ ref('synthetic_subscription_events') }}
