-- ARR at the latest month must equal the sum of every subscription event. Returns rows on failure.
with mart as (
    select arr_aud from {{ ref('mart_revenue_metrics_monthly') }}
    where month_start = cast('{{ var("as_of_month") }}' as date)
),
src as (
    select sum(arr_change_aud) as total
    from {{ ref('stg_subscription_events') }}
    where effective_month <= cast('{{ var("as_of_month") }}' as date)
)
select * from mart, src where abs(mart.arr_aud - src.total) > 0.01
