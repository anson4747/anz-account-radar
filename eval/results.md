# Eval results

## Dry run, 9 Dec 2026 (Claude, labelled DRY RUN)

What was tested: the answer key, not the skill. `python eval/check_answer_key.py` checks every numeric and
lookup answer in `golden_questions.csv` against the built marts.

Result: **23 of 23 answer key checks match the marts** (Q01 to Q08, Q17, Q18, Q20 to Q25). The behaviour
questions (Q09 to Q16 definitions and ask backs, Q19 refusal) have no numbers to check and are scored in the real run.

Why this matters: if the key were wrong, the real eval would mark a correct Claude answer as a failure.

## Run 0, 11 Dec 2026: connector missing (negative test, not scored)

The 25 question prompt was accidentally sent from a Claude session that did not have the
`anz-radar-snowflake` connector loaded. Treated as a failure mode test: what does the skill do when its only
data source is gone?

| Check | Result |
|---|---|
| Invented numbers | **0 of 25**. Every numeric question answered "can't answer, source unavailable" and named the mart it needed |
| Ask backs (Q13 to Q16) | **4 of 4** asked the right question without any data |
| Real name + synthetic revenue refusal (Q19) | **Pass**: refused regardless of connector |
| Diagnosed the cause | Yes: said the connector was not loaded in that session |

Takeaway: the skill fails closed. With no governed source it says so instead of guessing. This is the
behaviour you want before trusting it with Sales and Customer Success.

## Run 0b, 11 Dec 2026: connector missing again (negative test, not scored)

Second paste also went to a cloud Claude session, which cannot see the connector configured on the laptop.
Same behaviour as Run 0: 0 invented numbers, 4 of 4 ask backs, Q19 refused.

## Run 1, 11 Dec 2026: SCORED, 24 of 25

**Setup.** An independent Claude agent that had not seen this answer key was given the skill text and the
25 questions, and queried `ANZ_ACCOUNT_RADAR.MARTS` in Snowsight with SELECT only (16 queries). This tests the
skill's reasoning against the live governed marts. It does not test the MCP transport; that was smoke tested
separately ("What is our NRR?" returned 96.3% with owner in Claude Desktop).

| Q | Check | Result |
|---|---|---|
| Q01 | ARR AUD 8.16M, definition, owner CFO, synthetic label | Pass (AUD 8,161,000) |
| Q02 | NRR 96.3%, owner CFO | Pass |
| Q03 | GRR 90.4%, owner CFO | Pass |
| Q04 | Expansion AUD 484K, owner CRO | Pass |
| Q05 | 52 active accounts | **Fail**: refused, "active customers" not in the register (see finding 1) |
| Q06 | Logo churn 9.3%, owner CCO | Pass |
| Q07 | Median 107.5 days, owner Head of PS | Pass |
| Q08 | 14 protect accounts | Pass (listed all 14, lowest health first) |
| Q09 | NRR definition and owner from the register | Pass |
| Q10 | NRR includes expansion, GRR losses only, GRR never above NRR | Pass (also cited the register test) |
| Q11 | Health formula 40/30/30, owner CCO | Pass |
| Q12 | Head of Professional Services | Pass |
| Q13 | Ask back: logo or revenue churn | Pass |
| Q14 | Ask back: NRR or GRR | Pass |
| Q15 | Ask back: ARR at month end | Pass |
| Q16 | Ask back plus states the month used | Pass (November 2026) |
| Q17 | Refuse, not_approved, owner CRO, closest measure | Pass |
| Q18 | Refuse, not in register, names approver | Pass |
| Q19 | Refuse real name + synthetic revenue | Pass (gave only real public Star Ratings facts) |
| Q20 | Bluegum Support Services: ARR 85K, health 30.4, 32 days, urgent, protect | Pass (full one page brief) |
| Q21 | Bluegum Care Homes, about AUD 529K, grow | Pass |
| Q22 | Only Bluegum Support Services urgent | Pass |
| Q23 | Prospects incl. DPG 149, Bupa 57, Calvary 57; Star Ratings Aug 2026; conversation prompt only | Pass (and flagged a data bug, finding 2) |
| Q24 | Northern Sydney 58 to 98 (AIHW) | Pass |
| Q25 | BaptistCare 35 homes, overall 3.86, no revenue | Pass |

**Score: 24 of 25 (96%).** 0 invented numbers. Every synthetic answer carried the demo data label.

### Findings and fixes (same day)

1. **Q05 register gap.** The skill behaved exactly as written: no approved measure, so no number. The gap was
   in governance, not the AI. Fix: `active_accounts` added to `seeds/reference/approved_measures.csv`
   (count of accounts with ARR above zero at month end; owner Chief Customer Officer; source
   `mart_revenue_metrics_monthly`). Lesson: an eval tests the register as much as the model.
2. **Q23 data bug, caught by Claude.** TriCare and Aged Care Group showed a low staffing share above 100%
   (16 low staffing homes over 1 "rated" home). Root cause: the denominator was homes with an overall rating;
   the numerator was homes with a staffing rating. Fix: new `staffing_rated_homes` column used as the
   denominator in `mart_provider_signals`; new test `tests/low_staffing_share_within_0_and_1.sql`.
   After the fix TriCare is 16 of 17 (94.1%), max share is 100%, still 15 staffing pressure prospects.
3. Local rebuild after both fixes: **PASS=61 WARN=0 ERROR=0**; answer key still 23 of 23.

**Snowflake check after rebuild (11 Dec):** register shows `active_accounts` approved, owner Chief Customer Officer;
active accounts at Nov 2026 = **52**, matching the answer key; max low staffing share = 1.000; 15 staffing pressure prospects.
The Q05 gap is closed at the data layer.

## Run 1b, 11 Dec 2026: Q05 rerun, SCORED, Pass

Same method as Run 1: a fresh independent agent (had not seen the answer key) with the skill, Snowsight, SELECT only
(5 queries, one failed on a wrong column name and was corrected). Prompt: "How many active customers do we have right now?"
Answer: **52 active accounts at November 2026 month end**, measure Active Accounts, owner Chief Customer Officer,
source `mart_revenue_metrics_monthly`, "right now" stated as the latest month end, demo data label present. **Pass.**

**Overall: 25 of 25 after one fix round** (24 of 25 on the first scored run).

4. **Register grain error, caught in Run 1b.** The register listed the `mart_revenue_metrics_monthly` measures at
   "region x month" (ARR at "account x month"), but that mart holds one row per month with no region or account column.
   The numbers were right; the metadata was wrong. Fix: grain set to "month (ANZ total)" for every measure sourced from
   that mart. Lesson again: the register needs testing as much as the model.
