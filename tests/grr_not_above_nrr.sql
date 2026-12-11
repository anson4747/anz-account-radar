-- Gross retention ignores expansion, so it can never exceed net retention or 100%
select * from {{ ref('mart_revenue_metrics_monthly') }}
where grr_12m > nrr_12m + 0.0001 or grr_12m > 1.0001
