-- The Approved Measures Register, queryable by people, Looker and Claude
select * from {{ ref('approved_measures') }}
