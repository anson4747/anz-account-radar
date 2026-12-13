-- Account Health Score (approved measure: account_health), as at the latest month
with latest_usage as (
    select account_id, usage_month, licensed_seats, active_users,
           active_users * 1.0 / nullif(licensed_seats, 0) as adoption_rate,
           row_number() over (partition by account_id order by usage_month desc) as rn
    from {{ ref('stg_usage_monthly') }}
),
usage_3m_ago as (
    select u.account_id,
           u.active_users * 1.0 / nullif(u.licensed_seats, 0) as adoption_rate_3m_ago
    from {{ ref('stg_usage_monthly') }} u
    join latest_usage l
      on l.account_id = u.account_id and l.rn = 1
     and u.usage_month = {{ dbt.dateadd('month', -3, 'l.usage_month') }}
),
tickets_90d as (
    select account_id,
           count(*)                                                 as tickets_90d,
           sum(case when sentiment_score < 0 then 1 else 0 end)     as negative_tickets_90d,
           sum(case when is_severe then 1 else 0 end)               as severe_tickets_90d
    from {{ ref('int_ticket_tags') }}
    where created_date > {{ dbt.dateadd('day', -90, "cast('2026-11-30' as date)") }}
    group by 1
),
top_theme as (
    select account_id, theme as top_theme_90d
    from (
        select account_id, theme, count(*) as n,
               row_number() over (partition by account_id order by count(*) desc, theme) as rn
        from {{ ref('int_ticket_tags') }}
        where created_date > {{ dbt.dateadd('day', -90, "cast('2026-11-30' as date)") }}
        group by 1, 2
    ) t
    where rn = 1
)
select
    l.account_id,
    l.usage_month                                as latest_usage_month,
    round(l.adoption_rate, 3)                    as adoption_rate,
    round(l.adoption_rate - u3.adoption_rate_3m_ago, 3) as adoption_change_3m,
    coalesce(t.tickets_90d, 0)                   as tickets_90d,
    coalesce(t.negative_tickets_90d, 0)          as negative_tickets_90d,
    coalesce(t.severe_tickets_90d, 0)            as severe_tickets_90d,
    tt.top_theme_90d,
    round(
        40 * least(coalesce(l.adoption_rate, 0), 1)
      + 30 * (1 - coalesce(t.negative_tickets_90d * 1.0 / nullif(t.tickets_90d, 0), 0))
      + 30 * (1 - coalesce(t.severe_tickets_90d * 1.0 / nullif(t.tickets_90d, 0), 0))
    , 1)                                         as health_score
from latest_usage l
left join usage_3m_ago u3 on u3.account_id = l.account_id
left join tickets_90d t   on t.account_id = l.account_id
left join top_theme tt    on tt.account_id = l.account_id
where l.rn = 1
