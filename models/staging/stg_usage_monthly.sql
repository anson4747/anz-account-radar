-- SYNTHETIC: licensed seats vs weekly active users per account per month
select
    account_id,
    cast(usage_month as date)        as usage_month,
    cast(licensed_seats as integer)  as licensed_seats,
    cast(active_users as integer)    as active_users
from {{ ref('synthetic_usage_monthly') }}
