-- REAL PUBLIC DATA: named residential providers, footprint and quality signals (Star Ratings Aug 2026)
-- Signals are prompts for a conversation, never claims about a customer's business.
with homes as (
    select * from {{ ref('stg_public_star_ratings') }}
),
known as (
    select public_name, match_key from {{ ref('known_customers_public') }}
),
provider as (
    select
        provider_name,
        provider_key,
        count(*)                                                    as homes,
        count(distinct state)                                       as states,
        min(purpose)                                                as purpose,
        round(avg(overall_rating), 2)                               as avg_overall_rating,
        round(avg(staffing_rating), 2)                              as avg_staffing_rating,
        round(avg(compliance_rating), 2)                            as avg_compliance_rating,
        sum(case when staffing_rating <= 2 then 1 else 0 end)       as homes_staffing_2_or_less,
        sum(case when compliance_rating <= 2 then 1 else 0 end)     as homes_compliance_2_or_less,
        count(overall_rating)                                       as rated_homes,
        count(staffing_rating)                                      as staffing_rated_homes
    from homes
    group by 1, 2
)
select
    p.*,
    -- share uses homes WITH a staffing rating as the denominator (fixed 11 Dec 2026: was overall rated homes, gave shares above 100%)
    round(p.homes_staffing_2_or_less * 1.0 / nullif(p.staffing_rated_homes, 0), 3) as share_homes_low_staffing,
    k.public_name                                    as known_alayacare_customer,
    case when k.public_name is not null then true else false end as is_known_alayacare_customer,
    case
        when k.public_name is not null and p.homes >= 5
            then 'customer: residential footprint, check Residential module fit'
        when k.public_name is null and p.homes >= 10
             and p.homes_staffing_2_or_less * 1.0 / nullif(p.staffing_rated_homes, 0) >= 0.4
            then 'prospect: multi home group under staffing pressure (rostering, workforce)'
        when k.public_name is null and p.homes >= 10
            then 'prospect: multi home group'
        else null
    end as signal
from provider p
left join known k on p.provider_key like '%' || k.match_key || '%'
