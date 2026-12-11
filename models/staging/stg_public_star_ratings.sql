-- REAL PUBLIC DATA: Star Ratings quarterly extract, August 2026 (one row per residential aged care home)
select
    reporting_period,
    service_name,
    provider_name,
    lower(trim(provider_name))                        as provider_key,
    service_suburb,
    purpose,
    acpr_name,
    state,
    size,
    cast(nullif(cast(overall_rating as varchar), '') as integer)              as overall_rating,
    cast(nullif(cast(residents_experience_rating as varchar), '') as integer) as residents_experience_rating,
    cast(nullif(cast(compliance_rating as varchar), '') as integer)           as compliance_rating,
    cast(nullif(cast(staffing_rating as varchar), '') as integer)             as staffing_rating,
    cast(nullif(cast(quality_measures_rating as varchar), '') as integer)     as quality_measures_rating
from {{ ref('public_star_ratings') }}
