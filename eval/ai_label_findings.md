# AI ticket labels vs keyword rules (9 Dec 2026)

All tickets are SYNTHETIC. Claude (claude-opus-5-5) labelled every unique ticket text (87 texts, 446 tickets)
for theme and tone/churn risk; labels are frozen in seeds/synthetic/synthetic_ticket_ai_labels.csv.
Source: mart_ai_label_agreement and mart_ai_label_disagreements.

| Check | Result |
|---|---|
| Theme agreement | 100.0% |
| Negative direction agreement | 76.7% |
| at_risk recall (rules severe, Claude also at_risk) | 73.5% |
| at_risk precision (Claude at_risk, rules also severe) | 100.0% |

## What it found
- Theme: 100% agreement. Honest caveat: the synthetic tickets are built from 14 templates that contain the
  keywords, so this is easy for both methods. Real tickets would be messier.
- Tone: the keyword rule scores "Not urgent." as positive (+0.4) even when the ticket reports a fault
  (e.g. "Invoice totals do not match the funding statement ... Not urgent."). Claude reads these as negative.
  This is a defect in the rules, not in the AI, and it understates negative tickets in account health.
- Tone: the rules miss plain fault reports with no emotional words (e.g. "Participant contribution calculated
  incorrectly on statements") and score them neutral. Claude labels them negative.
- Churn risk: the rules treat "This is the third time this month" as severe; Claude labels it negative but not
  at_risk. Reasonable people could disagree: this is a definition decision for the Customer Success owner.

## Decision
Keep the rules as the primary tags for now (headline numbers and eval answers stay stable). Next step:
Customer Success owner reviews the 20 disagreement rows; if signed off, promote Claude labels (or Cortex
AI_CLASSIFY on a paid account) to drive account health, and re-run the eval.
