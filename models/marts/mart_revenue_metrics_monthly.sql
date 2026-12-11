-- Approved measures by month, defined once (see seeds/reference/approved_measures.csv)
with arr as (
    select * from {{ ref('int_account_arr_monthly') }}
),
paired as (
    select
        cur.month_start,
        cur.account_id,
        cur.arr_aud               as arr_now,
        prev.arr_aud              as arr_12m_ago
    from arr cur
    left join arr prev
        on prev.account_id = cur.account_id
       and prev.month_start = {{ dbt.dateadd('month', -12, 'cur.month_start') }}
),
expansion as (
    select
        s.month_start,
        sum(e.arr_change_aud) as expansion_arr_12m
    from {{ ref('month_calendar') }} s
    join {{ ref('stg_subscription_events') }} e
        on e.event_type = 'expansion'
       and e.effective_month >  {{ dbt.dateadd('month', -12, 'cast(s.month_start as date)') }}
       and e.effective_month <= cast(s.month_start as date)
    group by 1
)
select
    p.month_start,
    sum(p.arr_now)                                                        as arr_aud,
    count(case when p.arr_now > 0 then 1 end)                             as active_accounts,
    sum(case when p.arr_12m_ago > 0 then p.arr_12m_ago end)               as base_arr_12m_ago,
    count(case when p.arr_12m_ago > 0 then 1 end)                         as base_accounts_12m_ago,
    sum(case when p.arr_12m_ago > 0 then p.arr_now end)
        / nullif(sum(case when p.arr_12m_ago > 0 then p.arr_12m_ago end), 0)            as nrr_12m,
    sum(case when p.arr_12m_ago > 0 then least(p.arr_now, p.arr_12m_ago) end)
        / nullif(sum(case when p.arr_12m_ago > 0 then p.arr_12m_ago end), 0)            as grr_12m,
    1 - sum(case when p.arr_12m_ago > 0 then least(p.arr_now, p.arr_12m_ago) end)
        / nullif(sum(case when p.arr_12m_ago > 0 then p.arr_12m_ago end), 0)            as revenue_churn_12m,
    count(case when p.arr_12m_ago > 0 and p.arr_now = 0 then 1 end) * 1.0
        / nullif(count(case when p.arr_12m_ago > 0 then 1 end), 0)                      as logo_churn_12m,
    coalesce(max(x.expansion_arr_12m), 0)                                 as expansion_arr_12m
from paired p
left join expansion x on cast(x.month_start as date) = p.month_start
group by 1
