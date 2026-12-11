# 10 minute demo script (Director, Data and BI)

Screen share: README on GitHub, a terminal, Claude Desktop with the skill. Keep a backup screen recording in case anything fails live.

## 0:00 Open (30 seconds)
"You told Tara this role mostly helps Sales and Customer Success grow existing customers. So I built a small version of what I'd do in my first month: one set of approved numbers, a Claude skill that only answers from them, and proof that it does."

## 0:30 The problem (1 minute)
"Ask three people for ANZ net revenue retention and you get three numbers. I've lived this. At my current job the account count didn't match across systems: one counted active accounts only, the others included closed and settled. I got one definition locked and reissued the reports. This project starts from that lesson: definitions first, then AI."

## 1:30 The register (1.5 minutes)
Show `seeds/reference/approved_measures.csv` (or `mart_measures_register`).
"Nine approved measures. Each has one definition, one owner, one source model and one test. Pipeline coverage is deliberately not approved, so you'll see what the assistant does with it."

## 3:00 Live Claude (4 minutes)
1. "What is our NRR?" → 96.3%, definition, owner CFO, synthetic label.
2. "What's our churn?" → asks: logo or revenue churn? **Pause here. This is the point.**
3. "Brief me on Bluegum Support Services before the renewal call." → ARR 85K, health 30, renewal in 32 days, protect, billing ticket theme.
4. "What's our pipeline coverage?" → refuses, names the CRO as the owner to approve a definition.

## 7:00 The Radar (1.5 minutes)
"This part is real public data. Star Ratings for 2,600 homes: ten of your publicly listed customers and their residential footprint, and multi home groups under staffing pressure. That's a rostering conversation, not a claim about their business. AIHW services by region shows where home care is growing: Northern Sydney went from 58 to 98 services."

## 8:30 Proof (1 minute)
"`dbt build` on Snowflake: 60 steps, 30 tests, 17 seconds, service user with key pair login, cost capped by a resource monitor. My count of 2025 residential services reconciles to AIHW's published 2,590 exactly. ARR reconciles to every subscription event. And the eval harness: 25 golden questions, 3 runs each, scored for value, definition, owner and consistency." Show the score and one failure you fixed.

## 9:30 Close (30 seconds)
"In the role I'd do this with your real Snowflake data and your Looker models: agree the first measures with their owners, wire them into a Claude skill, baseline one Customer Success process, and run office hours until people use it without me."

## Likely questions and short answers
- **What's real?** Star Ratings, AIHW services and places, the public customer list and the published totals. Revenue, usage and tickets are synthetic with fictional names, never joined to real providers.
- **Why not a churn model?** On synthetic data its accuracy would mean nothing. Governed definitions plus an evaluated assistant is what the team can use on day one.
- **How does Cortex fit?** The macro calls `AI_CLASSIFY` behind one flag. My trial blocks AI functions without a card, so I measured Claude's labels against keyword rules instead: 76.7% agreement on tone, and it exposed a rules defect ("Not urgent." scored positive). AI labels are measured before they're trusted.
- **How is Claude kept safe on Snowflake?** Its own service user, a read only role on the marts schema, and an MCP server that only allows SELECT.
- **What would you change with real data?** Use the CRM's account IDs to match public providers, replace the price book with real pricing, and add renewal outcomes so the health score can be checked against what actually churned.
- **Did you use AI to build it?** Yes, Claude helped me build it, which is the job: using AI well, then checking every number it produces.
