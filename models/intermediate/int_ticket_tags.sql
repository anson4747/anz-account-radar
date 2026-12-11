-- Ticket tags from two methods, side by side:
-- 1. Primary tags (theme, sentiment_score, is_severe): Cortex AI functions on a paid Snowflake account
--    (var use_cortex), otherwise transparent keyword rules (macros/classify_ticket.sql).
-- 2. Claude labels (ai_theme, ai_sentiment): an LLM read of every unique ticket text, frozen as a
--    versioned seed so the labels are reproducible and reviewable.
-- Primary tags drive account health. Claude labels are measured against them in mart_ai_label_agreement
-- and only promoted once agreement and the reviewed disagreements are signed off.
with tickets as (
    select * from {{ ref('stg_tickets') }}
),
ai as (
    select ticket_text, ai_theme, ai_sentiment, tagged_by
    from {{ ref('synthetic_ticket_ai_labels') }}
)
select
    t.ticket_id,
    t.account_id,
    t.created_date,
    t.ticket_text,
    {{ ticket_theme('t.ticket_text') }}     as theme,
    {{ ticket_sentiment('t.ticket_text') }} as sentiment_score,
    {{ is_severe('t.ticket_text') }}        as is_severe,
    ai.ai_theme,
    ai.ai_sentiment,
    case ai.ai_sentiment
        when 'positive' then 0.4
        when 'neutral'  then 0.0
        when 'negative' then -0.5
        when 'at_risk'  then -0.8
    end                                      as ai_sentiment_score,
    ai.tagged_by                             as ai_tagged_by
from tickets t
left join ai on ai.ticket_text = t.ticket_text
