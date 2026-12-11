-- ARR per account at each month end = running total of every event up to that month
with spine as (
    select cast(month_start as date) as month_start from {{ ref('month_calendar') }}
),
accounts as (
    select distinct account_id from {{ ref('stg_subscription_events') }}
)
select
    a.account_id,
    s.month_start,
    coalesce(sum(e.arr_change_aud), 0) as arr_aud
from accounts a
cross join spine s
left join {{ ref('stg_subscription_events') }} e
    on e.account_id = a.account_id
   and e.effective_month <= s.month_start
group by 1, 2
