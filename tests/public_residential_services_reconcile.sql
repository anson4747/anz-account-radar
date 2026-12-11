-- Our count of 2025 residential services must equal AIHW's published total (2,590). Rows returned = failure.
with ours as (
    select count(*) as n from {{ ref('stg_public_services_places') }}
    where year = 2025 and program_type = 'Residential Care'
),
published as (
    select published_value as n from {{ ref('published_totals') }}
    where total_id = 'residential_services_2025'
)
select ours.n as our_count, published.n as published_count
from ours, published where ours.n <> published.n
