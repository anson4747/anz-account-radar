select * from {{ ref('mart_account_health') }}
where health_score < 0 or health_score > 100 or adoption_rate < 0 or adoption_rate > 1
