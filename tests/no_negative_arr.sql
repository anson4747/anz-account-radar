-- An account can never owe negative ARR: catches double counted churn events
select * from {{ ref('int_account_arr_monthly') }} where arr_aud < -0.01
