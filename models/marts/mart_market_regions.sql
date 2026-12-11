-- REAL PUBLIC DATA: where the aged care market is growing, by planning region (2024 vs 2025)
with counts as (
    select
        state,
        acpr_name,
        sum(case when year = 2024 and program_type = 'Home Care' then 1 else 0 end)        as home_care_services_2024,
        sum(case when year = 2025 and program_type = 'Home Care' then 1 else 0 end)        as home_care_services_2025,
        sum(case when year = 2024 and program_type = 'Residential Care' then 1 else 0 end) as residential_services_2024,
        sum(case when year = 2025 and program_type = 'Residential Care' then 1 else 0 end) as residential_services_2025,
        sum(case when year = 2024 and program_type = 'Residential Care' then operational_places else 0 end) as residential_places_2024,
        sum(case when year = 2025 and program_type = 'Residential Care' then operational_places else 0 end) as residential_places_2025,
        sum(case when year = 2025 and program_type = 'Home Care' and organisation_type = 'Private' then 1 else 0 end) as home_care_private_2025
    from {{ ref('stg_public_services_places') }}
    group by 1, 2
)
select
    *,
    home_care_services_2025 - home_care_services_2024     as home_care_services_change,
    residential_places_2025 - residential_places_2024     as residential_places_change,
    round(home_care_private_2025 * 1.0 / nullif(home_care_services_2025, 0), 3) as home_care_private_share_2025
from counts
