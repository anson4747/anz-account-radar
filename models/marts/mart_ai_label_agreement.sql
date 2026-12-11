-- How far can the AI labels be trusted? Agreement between Claude labels and the primary rules,
-- measured on every ticket. A disagreement is not automatically an AI error: the review list
-- (mart_ai_label_disagreements) is what a human checks before the AI labels drive health scores.
with t as (
    select * from {{ ref('int_ticket_tags') }}
),
scored as (
    select
        count(*)                                                                       as tickets,
        sum(case when theme = ai_theme then 1 else 0 end)                              as theme_agree,
        sum(case when (sentiment_score < 0) = (ai_sentiment in ('negative', 'at_risk')) then 1 else 0 end) as direction_agree,
        sum(case when is_severe and ai_sentiment = 'at_risk' then 1 else 0 end)        as severe_both,
        sum(case when is_severe then 1 else 0 end)                                     as severe_rules,
        sum(case when ai_sentiment = 'at_risk' then 1 else 0 end)                      as at_risk_ai
    from t
)
select 'theme_agreement_pct' as check_name,
       round(100.0 * theme_agree / tickets, 1) as value_pct,
       'Share of tickets where Claude and the rules give the same theme' as description
from scored
union all
select 'negative_direction_agreement_pct',
       round(100.0 * direction_agree / tickets, 1),
       'Share of tickets where both agree whether the ticket is negative'
from scored
union all
select 'at_risk_recall_pct',
       round(100.0 * severe_both / nullif(severe_rules, 0), 1),
       'Of tickets the rules flag as severe, share Claude also labels at_risk'
from scored
union all
select 'at_risk_precision_pct',
       round(100.0 * severe_both / nullif(at_risk_ai, 0), 1),
       'Of tickets Claude labels at_risk, share the rules also flag as severe'
from scored
