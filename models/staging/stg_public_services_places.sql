-- REAL PUBLIC DATA: AIHW services and places CURF, 30 June 2024 and 2025 (de-identified, no provider names)
select
    cast(year as integer)        as year,
    state,
    cast(acpr_code_2018 as varchar) as acpr_code,
    acpr_name_2018               as acpr_name,
    ra_name_2016                 as remoteness,
    mmm_name_2019                as mmm_name,
    program_type,
    organisation_type,
    nullif(cast(service_size as varchar), '')       as service_size_band,
    cast(nullif(cast(operational_places as varchar), '') as integer) as operational_places
from {{ ref('public_services_places') }}
