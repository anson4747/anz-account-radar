-- SYNTHETIC: support tickets with free text
select
    ticket_id,
    account_id,
    cast(created_date as date) as created_date,
    ticket_text,
    status
from {{ ref('synthetic_tickets') }}
