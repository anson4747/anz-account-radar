# Teach back pack: be able to say all of this without notes

Cover the answer, say it out loud, then check. If you can't say it in under 30 seconds, practise again.

## The big picture
1. **What is the project in one sentence?** One governed source of truth that tells ANZ Sales and Customer Success which customers to grow and which to protect, with a Claude skill that only answers from approved measures and an eval that proves it.
2. **Why build it this way?** If definitions aren't fixed first, an AI assistant just repeats the confusion faster. So: definitions, then pipeline, then AI, then proof.
3. **What's real and what's synthetic?** Real: Star Ratings (2,600 homes, 652 providers), AIHW services and places 2024 and 2025, the public customer list, published totals. Synthetic: the 60 accounts, revenue events, usage, tickets and implementations, all with fictional names.

## The pipeline (dbt)
4. **Seeds:** CSV files dbt loads as tables. Public data was converted from the original Excel files without changing values (`scripts/prepare_public.py`).
5. **Staging:** one view per source; casts types and renames columns. No business logic.
6. **Intermediate:** `int_account_arr_monthly` (ARR per account per month = running total of every event up to that month), `int_account_modules`, `int_ticket_tags` (the AI tagging).
7. **Marts:** the tables people and Claude use: revenue metrics, account health, account brief, provider signals, market regions, measures register.
8. **Why a month calendar seed?** Generating a list of months is written differently in DuckDB and Snowflake; a small calendar table works the same in both.
9. **How does the same project run on DuckDB and Snowflake?** Cross database macros (`dbt.dateadd`, `dbt.datediff`) and adapter dispatch for the AI functions. Only `profiles.yml` changes.

## The measures
10. **ARR:** annualised value of active subscriptions at month end. Owner CFO.
11. **NRR (12 months):** ARR today from customers who existed 12 months ago, divided by their ARR 12 months ago. Includes expansion. 96.3%.
12. **GRR:** same base, but each account is capped at its starting ARR, so only losses count. Can never exceed NRR or 100%. 90.4%.
13. **Why both?** NRR can hide churn if expansion is big. GRR shows the leak on its own.
14. **Logo churn vs revenue churn:** customers lost (9.3%, 5 of 54) vs ARR lost (9.6%). Different questions, different owners.
15. **Health score:** 40 × adoption + 30 × (1 minus negative ticket share in 90 days) + 30 × (1 minus severe ticket share). Simple and explainable on purpose; with real data I'd check it against actual renewals.
16. **Recommended play:** protect if health under 65 or ARR fell over 12 months; grow if health 85+, adoption not falling and modules still to buy; otherwise watch.

## The tests
17. **The test you're proudest of?** `public_residential_services_reconcile`: my 2025 residential services count equals AIHW's published 2,590 exactly. If the source changes, the build fails.
18. **Another one?** `arr_reconciles_to_events`: ARR in the mart must equal the sum of every subscription event. Catches double counting.
19. **`grr_not_above_nrr`:** a logic test. If it fails, a formula is wrong.

## The AI
20. **Where is AI?** Three places: in the pipeline (ticket labels, measured against a baseline), at the front door (the Claude skill), and in the proof (the eval harness).
21. **How does Cortex fit?** The dbt macro calls `AI_CLASSIFY` behind a flag (`use_cortex`). New accounts block the legacy `SNOWFLAKE.CORTEX` functions, and trials without a card block AI functions, so the flag is off and keyword rules run instead. In AlayaCare's paid account it's one variable to switch on.
21a. **Then where did the AI labels come from?** Claude read all 87 unique ticket texts once and the labels are frozen as a versioned seed. Frozen means reproducible: the same build gives the same numbers, and a reviewer can see every label.
21b. **What did comparing them find?** Theme 100% (easy, templated text). Tone 76.7%. The rules scored "Not urgent." fault tickets as positive; Claude read them as negative. The AI exposed a defect in the baseline. AI labels don't drive health until the Customer Success owner signs off the 20 disagreement rows.
22. **How is the skill kept honest?** It must read the measures register first, use only the approved formula and mart, quote definition and owner, ask back on ambiguous words, refuse unapproved measures, and label synthetic data.
23. **What is MCP?** The standard way Claude connects to tools and data. Here a read only DuckDB (or Snowflake) connector lets Claude run SQL but never change data.
24. **What does the eval measure?** 25 golden questions × 3 runs: right value or behaviour, definition quoted, owner named, data labelled, same answer every run.

## Snowflake setup
28. **How does dbt log in?** As `DBT_SVC`, a service user with key pair authentication and the least privilege `RADAR_DEVELOPER` role. No password in any file, no MFA prompt to break automation. The private key never leaves the laptop and is git ignored.
29. **How does Claude log in?** As a separate service user, `CLAUDE_MCP_SVC`, with `RADAR_READER`: SELECT on MARTS only. The MCP server also blocks every statement except SELECT. Two layers, and query history shows which queries came from Claude.
30. **How do you control cost?** X-Small warehouse, auto suspend after 60 seconds, a resource monitor that alerts at 50% and 80% and suspends at 20 credits a month, and a query tag on every dbt query so spend can be traced to this project. The full build takes about 17 seconds.

## The public signals
25. **What does "staffing pressure" mean in the Radar?** 40% or more of a provider's homes with a staffing rating have a Star Ratings staffing rating of 2 or less. It's a conversation prompt about rostering and workforce, never a claim.
26. **Why only residential for named providers?** Star Ratings only covers residential homes, and the AIHW file is de-identified, so it powers regional views only.
27. **Biggest limitation?** Name matching. Blue Care trades as UnitingCare Queensland; Arete has several legal entities. With real CRM data I'd match on ABN.

## The eval (11 Dec 2026)
31. **What was the score?** 24 of 25 on the scored run, from an independent Claude agent that had not seen the answer key, querying the live Snowflake marts. 0 invented numbers.
32. **What was the miss?** "How many active customers?" The skill refused because active accounts was not in the Approved Measures Register. The AI followed the rules; the register had a gap. I added `active_accounts` with an owner. Lesson: an eval tests your governance, not only the model.
33. **What else did it find?** A real data bug. Claude flagged two providers with a staffing share above 100%. The numerator counted homes with a staffing rating, the denominator homes with an overall rating. I fixed the denominator and added a test so it can never happen again.
34. **What happens with no data connection?** Two accidental runs with no connector: 0 numbers invented, ask backs and refusals still correct. It fails closed.
35. **What did the eval NOT test?** The MCP transport itself (that was a separate smoke test: "What is our NRR?" gave 96.3% in Claude Desktop). Run 1 queried Snowflake through the browser.

## Questions to practise out loud
- "Walk me through what happens when someone asks the skill 'what's our churn'."
- "Why should I trust the health score?"
- "If NRR is 96% but GRR is 90%, what does that tell you?"
- "What would you do in your first 30 days with our real data?"
