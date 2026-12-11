# ANZ Account Radar

**One governed source of truth that tells ANZ Sales and Customer Success which existing customers to grow and which to protect, with an AI assistant that only answers from approved measures, and proof that it does.**

Built as a working prototype for a home and community care SaaS business in Australia and New Zealand: Snowflake, dbt, Looker (LookML), Claude skills and MCP.

---

## The problem

Ask three people for "ANZ net revenue retention" and you get three numbers. Sales, Customer Success and Finance each pull from different places and define churn differently. Add an AI assistant on top and it repeats the confusion faster and more confidently.

This project fixes the definitions first, then puts AI on top of them.

## What it does

| Layer | What it gives the team |
|---|---|
| **Approved Measures Register** | 10 approved measures (ARR, NRR, GRR, revenue churn, logo churn, expansion ARR, active accounts, time to go live, account health, adoption), each with one definition, one owner, one source model and one test. 1 deliberately unapproved measure (pipeline coverage) so the AI has something to refuse. |
| **Account Brief mart** | One row per account: ARR now vs 12 months ago, health score, adoption trend, ticket themes, renewal flag, white space modules, and a recommended play (**grow / protect / watch**). |
| **Public market Radar** | Real government data: named residential providers from the August 2026 Star Ratings extract (homes, ratings, staffing pressure, publicly listed customer flag) and AIHW services and places by planning region, 2024 vs 2025. |
| **AI in the pipeline** | Support tickets are tagged by theme and sentiment inside dbt: transparent keyword rules by default, Snowflake `AI_CLASSIFY` on a paid account (`use_cortex: true`), and a frozen set of Claude labels compared against the rules (see below). |
| **AI at the front door** | A Claude skill (`skill/anz-account-brief/SKILL.md`) that answers only from the marts and the register, quotes the definition and owner, asks back on ambiguous terms ("logo or revenue churn?"), and refuses unapproved measures. |
| **AI with proof** | An evaluation harness (`eval/`): 25 golden questions scored for correct value, definition, owner, labelling, ask backs and refusals. **24 of 25 on the first scored run**; the miss and a data bug it exposed were fixed in the same day (see below). |

## Real vs synthetic (read this first)

| Data | Source | Status |
|---|---|---|
| Star Ratings, 2,600 residential homes, 652 named providers | Department of Health, Disability and Ageing, quarterly extract August 2026 | **Real, public** |
| Services and places by planning region, 30 June 2024 and 2025 | AIHW GEN services and places CURF (de-identified) | **Real, public** |
| Publicly listed customers (13) | Logos and case studies on the vendor's public website | **Real, public** |
| Published totals used for reconciliation | AIHW, Aged Care Quality and Safety Commission, Support at Home data report | **Real, public** |
| 60 accounts, subscriptions, usage, 446 tickets, implementations | `scripts/generate_synthetic.py` (fixed seed) | **Synthetic, fictional names only** |

Rule: real provider names are **never** joined to synthetic revenue, health or tickets.

## Headline results (synthetic revenue layer, as at November 2026)

- ARR AUD 8.16M across 52 active accounts
- NRR 96.3%, GRR 90.4%, logo churn 9.3%, expansion ARR AUD 484K (12 months)
- Median time to go live: 107.5 days
- 25 accounts to **grow** (indicative white space about AUD 2.1M), 14 to **protect**, 1 urgent renewal at risk

## Proof it reconciles

`dbt build` runs **31 data tests** across 18 models and 12 seeds (61 steps, all passing locally and on Snowflake), including:

- `public_residential_services_reconcile`: our count of 2025 residential services equals AIHW's published total exactly (**2,590 = 2,590**)
- `star_ratings_homes_within_market`: Star Ratings homes and providers sit within AIHW's published market size
- `arr_reconciles_to_events`: ARR equals the sum of every subscription event
- `grr_not_above_nrr`, `nrr_within_bounds`, `no_negative_arr`, `health_score_between_0_and_100`
- `low_staffing_share_within_0_and_1`: added after the eval caught provider shares above 100%
- unique, not null and accepted values tests on every mart, including both sets of ticket labels (rules and Claude)

## Project layout

```
seeds/public/        real public data (CSV converted from the original Excel files)
seeds/synthetic/     synthetic CRM, usage, tickets, implementations
seeds/reference/     approved measures register, known customers, published totals, month calendar
models/staging/      one view per source, typed and renamed
models/intermediate/ ARR by account and month, modules held, AI ticket tags
models/marts/        revenue metrics, account health, account brief, provider signals, market regions, measures register
macros/              warehouse aware AI functions (Cortex on Snowflake, fallback locally)
tests/               reconciliation and business rule tests
skill/               Claude skill: anz-account-brief
eval/                golden questions, score sheet, scorer
lookml/              LookML views mirroring the register
snowflake/           warehouse setup, Claude read only role, MCP tool config
claude/              Claude Desktop config and the packaged skill
docs/                demo script, baseline card, enablement plan
```

## Run it

Local (no accounts needed):

```bash
pip install -r requirements.txt
python scripts/generate_synthetic.py      # optional: data is already in seeds/
DBT_PROFILES_DIR=. dbt build              # 61 steps, about 12 seconds
```

Snowflake (trial account, no card):

1. Run `snowflake/setup.sql` in a Snowsight worksheet (highlight everything, then Run): X-Small warehouse with
   60 second auto suspend, a resource monitor that suspends at 20 credits a month, and a least privilege
   `RADAR_DEVELOPER` role.
2. `python scripts/make_keypair.py` creates a key pair for the `DBT_SVC` service user (key stays in the git ignored
   `.snowflake_keys/`; the script prints the SQL with the public key only).
3. Set `SNOWFLAKE_ACCOUNT` in your terminal, then `DBT_PROFILES_DIR=. dbt build --target snowflake`
   (61 of 61 pass). Every query carries the tag `anz_account_radar` for cost tracking.
4. Claude reads the marts through MCP as `CLAUDE_MCP_SVC` (role `RADAR_READER`, SELECT on MARTS only):
   `snowflake/claude_reader.sql` and `docs/claude_setup.md`.

To rebuild the public seeds from the original files, download them into `raw_public/` (links in `scripts/prepare_public.py`) and run `python scripts/prepare_public.py`.

## Evaluation: does Claude give the governed answer?

Scored 11 Dec 2026 against `eval/golden_questions.csv`. Full answers and scoring: `eval/results.md`.

| Run | Setup | Result |
|---|---|---|
| 0a, 0b | Claude with the skill but **no data connection** | 0 of 25 numbers invented; all 4 ask backs and the real name refusal still correct. The skill fails closed. |
| 1 | Independent Claude agent (had not seen the answer key) with the skill, querying the Snowflake marts with SELECT only | **24 of 25 pass** |

What the eval found, and the fix:

1. **Register gap (Q05, "How many active customers?")**: the skill correctly refused because "active accounts"
   was not in the Approved Measures Register, but Sales expects a number. Fix: `active_accounts` added to the
   register (owner Chief Customer Officer). The skill was right; the governance was incomplete.
2. **Data bug the AI spotted (Q23)**: Claude flagged two providers with a low staffing share above 100%. Root cause:
   the denominator counted homes with an overall rating, not homes with a staffing rating. Fixed in
   `mart_provider_signals` and locked with a new test, `low_staffing_share_within_0_and_1`.

## AI ticket labels: measured, not trusted

Ticket theme and tone come from two methods side by side. The primary tags (which drive account health) use
Snowflake AI functions on a paid account (`--vars '{use_cortex: true}'`) or transparent keyword rules. Claude
labelled every unique ticket text once, frozen as a versioned seed. `mart_ai_label_agreement` measures them
against each other: theme 100%, negative direction 76.7%, at risk recall 73.5%, precision 100%. The comparison
exposed a defect in the rules: "Not urgent." fault tickets were scored as positive. Details: `eval/ai_label_findings.md`.

Why Cortex is off: new Snowflake accounts block the legacy `SNOWFLAKE.CORTEX.*` functions, and trial accounts
without a payment method block the AI functions (`AI_CLASSIFY`, `AI_SENTIMENT`). The code is ready behind one flag.

## Known limits

- The revenue, usage and ticket layer is synthetic; the definitions and pipeline are the point, not the numbers.
- AIHW services and places data is de-identified, so it powers regional market views only. Named provider signals come from Star Ratings, which covers residential care only.
- Provider names are matched to the public customer list by simple name keys; some groups trade under brands (for example Blue Care is operated by UnitingCare Queensland) and some operate several legal entities.
- The white space estimate uses an indicative price book, not real pricing.
- Signals are prompts for a conversation, never claims about a provider's business.
