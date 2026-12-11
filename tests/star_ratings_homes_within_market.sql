-- Cross source check: rated homes (Star Ratings) cannot exceed residential services (AIHW) by more than 2%,
-- and named providers cannot exceed AIHW's published residential provider count by more than 2%.
with sr as (
    select count(*) as homes, count(distinct provider_key) as providers from {{ ref('stg_public_star_ratings') }}
),
pub as (
    select
        max(case when total_id = 'residential_services_2025' then published_value end)  as services,
        max(case when total_id = 'residential_providers_2025' then published_value end) as providers
    from {{ ref('published_totals') }}
)
select * from sr, pub
where sr.homes > pub.services * 1.02 or sr.providers > pub.providers * 1.02
