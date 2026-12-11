-- One row per account: everything Sales and Customer Success need before a call.
-- This is the only table the Claude skill reads for account questions.
with arr_now as (
    select account_id, arr_aud as arr_now
    from {{ ref('int_account_arr_monthly') }}
    where month_start = cast('{{ var("as_of_month") }}' as date)
),
arr_prev as (
    select account_id, arr_aud as arr_12m_ago
    from {{ ref('int_account_arr_monthly') }}
    where month_start = {{ dbt.dateadd('month', -12, "cast('" ~ var("as_of_month") ~ "' as date)") }}
),
modules as (
    select
        account_id,
        max(case when module = 'family_portal'        and module_arr_aud > 0 then 1 else 0 end) as has_family_portal,
        max(case when module = 'client_intelligence'  and module_arr_aud > 0 then 1 else 0 end) as has_client_intelligence,
        max(case when module = 'alayaflow_agents'     and module_arr_aud > 0 then 1 else 0 end) as has_alayaflow_agents,
        max(case when module = 'ndis_billing'         and module_arr_aud > 0 then 1 else 0 end) as has_ndis_billing,
        max(case when module = 'residential_clinical' and module_arr_aud > 0 then 1 else 0 end) as has_residential_clinical,
        max(case when module = 'core_platform' then module_arr_aud else 0 end)                 as core_arr
    from {{ ref('int_account_modules') }}
    group by 1
),
base as (
    select
        a.account_id,
        a.account_name,
        a.segment,
        a.state,
        a.size_band,
        a.active_clients,
        a.csm_owner,
        a.ae_owner,
        a.renewal_date,
        {{ dbt.datediff("cast('2026-11-30' as date)", 'a.renewal_date', 'day') }} as days_to_renewal,
        i.implementation_status,
        {{ dbt.datediff('i.contract_signed_date', 'i.go_live_date', 'day') }}       as time_to_go_live_days,
        coalesce(n.arr_now, 0)                       as arr_now,
        coalesce(p.arr_12m_ago, 0)                   as arr_12m_ago,
        coalesce(n.arr_now, 0) - coalesce(p.arr_12m_ago, 0) as arr_change_12m,
        h.adoption_rate,
        h.adoption_change_3m,
        h.tickets_90d,
        h.negative_tickets_90d,
        h.severe_tickets_90d,
        h.top_theme_90d,
        h.health_score,
        m.has_family_portal,
        m.has_client_intelligence,
        m.has_alayaflow_agents,
        m.has_ndis_billing,
        m.has_residential_clinical,
        m.core_arr
    from {{ ref('stg_accounts') }} a
    left join {{ ref('stg_implementations') }} i on i.account_id = a.account_id
    left join arr_now n  on n.account_id = a.account_id
    left join arr_prev p on p.account_id = a.account_id
    left join {{ ref('mart_account_health') }} h on h.account_id = a.account_id
    left join modules m on m.account_id = a.account_id
),
whitespace as (
    select
        *,
        -- modules that fit the segment but are not held yet
        (case when coalesce(has_client_intelligence, 0) = 0 then 1 else 0 end)
      + (case when coalesce(has_alayaflow_agents, 0) = 0 then 1 else 0 end)
      + (case when segment in ('disability', 'mixed') and coalesce(has_ndis_billing, 0) = 0 then 1 else 0 end)
      + (case when segment in ('residential', 'mixed') and coalesce(has_residential_clinical, 0) = 0 then 1 else 0 end)
                                                   as whitespace_module_count,
        -- indicative list price uplift for missing modules (same ratios as the price book in the generator)
        round(coalesce(core_arr, 0) * (
            (case when coalesce(has_client_intelligence, 0) = 0 then 0.18 else 0 end)
          + (case when coalesce(has_alayaflow_agents, 0) = 0 then 0.25 else 0 end)
          + (case when segment in ('disability', 'mixed') and coalesce(has_ndis_billing, 0) = 0 then 0.15 else 0 end)
          + (case when segment in ('residential', 'mixed') and coalesce(has_residential_clinical, 0) = 0 then 0.35 else 0 end)
        ), 0)                                      as whitespace_arr_estimate
    from base
)
select
    *,
    case
        when arr_now = 0 and arr_12m_ago > 0 then 'churned'
        when arr_now = 0 then 'implementing'
        when health_score < 65 or arr_change_12m < 0 then 'protect'
        when health_score >= 85 and coalesce(adoption_change_3m, 0) >= 0 and whitespace_module_count > 0 then 'grow'
        else 'watch'
    end as recommended_play,
    case
        when arr_now > 0 and days_to_renewal <= 180 and (health_score < 65 or arr_change_12m < 0) then 'urgent: renewal at risk'
        when arr_now > 0 and days_to_renewal <= 180 then 'renewal in next 6 months'
        else null
    end as renewal_flag
from whitespace
