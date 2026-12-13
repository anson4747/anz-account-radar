select * from {{ ref('mart_revenue_metrics_monthly') }}
where nrr_12m is not null and (nrr_12m < 0 or nrr_12m > 2)
