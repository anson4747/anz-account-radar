-- Review queue: unique ticket texts where Claude and the rules disagree, with how many tickets each affects
select
    ticket_text,
    theme                                      as rules_theme,
    ai_theme,
    case when sentiment_score < 0 then 'negative' when sentiment_score > 0 then 'positive' else 'neutral' end as rules_direction,
    ai_sentiment,
    count(*)                                   as tickets_affected
from {{ ref('int_ticket_tags') }}
where theme <> ai_theme
   or (sentiment_score < 0) <> (ai_sentiment in ('negative', 'at_risk'))
group by 1, 2, 3, 4, 5
order by tickets_affected desc, ticket_text
