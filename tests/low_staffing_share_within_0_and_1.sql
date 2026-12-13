-- Found by the 11 Dec 2026 eval: share_homes_low_staffing was above 1 for TriCare and Aged Care Group.
-- A share can never exceed 100%. Returns failing rows.
select provider_name, share_homes_low_staffing
from {{ ref('mart_provider_signals') }}
where share_homes_low_staffing < 0 or share_homes_low_staffing > 1
