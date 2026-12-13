<p align="center">
  <img src="docs/img/hero.jpg" alt="ANZ Account Radar: one trusted set of revenue numbers and an AI assistant that only answers from them" width="100%">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Snowflake-AWS%20Sydney-29B5E8?logo=snowflake&logoColor=white" alt="Snowflake">
  <img src="https://img.shields.io/badge/dbt-61%20steps%20passing-FF694B?logo=dbt&logoColor=white" alt="dbt">
  <img src="https://img.shields.io/badge/data%20tests-31%20passing-2DD4BF" alt="31 data tests">
  <img src="https://img.shields.io/badge/AI%20eval-25%20of%2025-4ADE80" alt="AI eval 25 of 25">
  <img src="https://img.shields.io/badge/Claude-skill%20%2B%20MCP-D97757" alt="Claude skill and MCP">
  <img src="https://img.shields.io/badge/Looker-LookML-4285F4?logo=looker&logoColor=white" alt="LookML">
</p>

# ANZ Account Radar

## In 30 seconds

Ask three teams for "net revenue retention" and you often get three different numbers. Sales, Customer Success and Finance each pull from a different system and define churn a little differently. Put an AI chatbot on top of that and it repeats the confusion, only faster and more confidently.

**ANZ Account Radar fixes the numbers first, then puts AI on top of them.** It is a working prototype for the Sales and Customer Success teams of a home care, disability and aged care software company in Australia and New Zealand. For every customer it answers three questions:

| Who is growing? | Who might leave? | Who do we call first? |
|:---:|:---:|:---:|
| 25 accounts flagged **grow**, with about AUD 2.1M of indicative white space | 14 accounts flagged **protect**, with the reason for each | Renewals ranked, 1 flagged **urgent: renewal at risk** |

It is built on the tools a modern data and AI team uses: **Snowflake, dbt, SQL, Looker (LookML), Claude skills and MCP, and GitHub Actions.**

> **The one rule:** one question, one approved definition, one answer. If two people ask the same question, they get the same number and the same definition, whether they ask a dashboard, a colleague or the AI.

## How it works

```mermaid
flowchart LR
    A["Real public data<br/>Star Ratings, AIHW"] --> C[("Snowflake<br/>raw layer")]
    B["Synthetic company data<br/>accounts, revenue, usage, tickets"] --> C
    C --> D["dbt staging<br/>7 tidy views"]
    D --> E["dbt intermediate<br/>3 models"]
    E --> F[("Marts<br/>8 trusted tables")]
    F --> G["Approved Measures Register<br/>10 measures, 1 owner each"]
    F --> H{{"Claude skill<br/>read only, via MCP"}}
    G --> H
    F --> L["Looker views<br/>LookML"]
    H --> I(["Sales and Customer Success"])
    T["31 automated data tests"] -.-> F
    V["25 question AI evaluation"] -.-> H
```

1. **Data comes in** from real government sources and a synthetic copy of a software company's customer data (real revenue data is private).
2. **Snowflake and dbt clean it** in three layers, and every build runs 31 automated tests.
3. **The Approved Measures Register** gives every number one definition, one formula, one owner and one test.
4. **A Claude skill answers questions** for Sales and Customer Success, reading only the finished tables, and refuses anything that is not approved.
5. **An evaluation scores the AI** against 25 questions with known answers, so its behaviour is proven, not assumed.

## What a Customer Success Manager gets

Ask for a brief before a renewal call and you get one page, built only from governed tables. This account is fictional.

<img src="docs/img/account_brief.jpg" alt="Account brief for a fictional customer: ARR down, health 30, renewal in 32 days, play protect" width="100%">

Every account gets a health score from 0 to 100 and a recommended play from simple, readable rules:

<img src="docs/img/health_and_plays.jpg" alt="Health score formula and accounts by play: grow 25, watch 13, protect 14" width="100%">

## The AI part

### 1. At the front door: a Claude skill that cannot make numbers up

<img src="docs/img/claude_answers.jpg" alt="Claude answering NRR with definition and owner, asking back on churn, refusing pipeline coverage" width="100%">

The skill ([`skill/anz-account-brief/SKILL.md`](skill/anz-account-brief/SKILL.md)) always:

- **checks the register first** and uses only the approved formula and source table
- **asks back when a word is ambiguous** ("logo churn or revenue churn?") instead of silently picking one
- **answers in a fixed shape:** number, definition, owner, source and month
- **labels demo data** on every answer that uses synthetic tables
- **refuses** unapproved measures, and never mixes real provider names with synthetic revenue
- **suggests, never acts:** no emails, no record updates; a person decides

### 2. Inside the pipeline: AI labels measured before they are trusted

Support tickets are tagged by theme and tone. Keyword rules run by default, Snowflake `AI_CLASSIFY` takes over on a paid account with one flag, and Claude's labels are frozen as a versioned seed and measured against the rules. The comparison found a real bug: tickets saying "Not urgent." were being scored as positive.

<img src="docs/img/ai_ticket_labels.jpg" alt="Three labelling methods and agreement: theme 100 percent, negative 76.7 percent" width="100%">

### 3. Safe by design

<img src="docs/img/safety_layers.jpg" alt="Safety layers: own service user, read only role on marts, MCP server allows SELECT only, skill suggests only" width="100%">

## The governance core: the Approved Measures Register

<img src="docs/img/register.jpg" alt="Register of 11 measures with owners; pipeline coverage not approved" width="100%">

Ten measures are approved, each with one owner. Pipeline coverage is deliberately left unapproved, so the AI has something it must refuse. If a number is not in the register, it does not get quoted.

<img src="docs/img/nrr_vs_grr.jpg" alt="NRR and GRR explained with a worked example: NRR 102 percent, GRR 87 percent" width="100%">

## Proof: tests and AI evaluation

<img src="docs/img/eval.jpg" alt="25 golden questions; Run 0 invented no numbers, Run 1 24 of 25, fix, Run 1b 25 of 25" width="100%">

- **31 data tests** run on every build, including our 2025 residential services count matching AIHW's published total exactly (**2,590 = 2,590**) and ARR reconciling to every subscription event.
- **The AI evaluation** scored 24 of 25 on the first run. The miss was a gap in the register, not the AI: "active customers" was not defined yet, so the skill correctly refused. The measure was added and a fresh rerun passed: **25 of 25 after one fix round.** Along the way Claude also caught a real data bug (a staffing share above 100%), now locked with a new test.

## Looking outward: the public market radar

Real public data only. It shows where home care is growing and which multi home providers are under staffing pressure, as a reason to start a conversation, never a claim about a provider's business.

<img src="docs/img/market_radar.jpg" alt="Home care service growth by region and provider signals from Star Ratings" width="100%">

## Who it helps

| Who | What they get |
|---|---|
| **Customer Success Managers** | A one page renewal brief from a single question, with the same numbers as everyone else |
| **Account Executives** | A ranked list of accounts to grow, and which modules they don't own yet |
| **Leaders** | One NRR in every meeting, with a named owner behind every definition |
| **The data team** | Definitions in version control, tests on every build, and an AI that can be audited |

## Rolling it out to a team

A tool only matters if people use it. The repo includes the enablement plan as well as the build:

- **Baseline first** ([`docs/baseline_card.md`](docs/baseline_card.md)): time the manual renewal brief before AI, then again after, and count mismatched figures. No benefit is claimed until it is measured.
- **Four weeks of office hours** ([`docs/enablement_plan.md`](docs/enablement_plan.md)): what never goes in a prompt, bring your own account, grow plays for Sales, then a retro that queues the next measures for approval.
- **A half day hackathon brief:** "build one Claude workflow that saves your team an hour a week", judged on time saved, accuracy and reuse.

## Roadmap

<img src="docs/img/roadmap.jpg" alt="Roadmap: Snowflake AI tagging, Claude for the whole team, Looker, churn prediction, Slack radar, CRM matching, eval in CI, drafts with approval" width="100%">

| Status | Feature | How |
|---|---|---|
| **Code ready** | Snowflake AI ticket tagging | `use_cortex: true` on a paid account switches the dbt macro to `AI_CLASSIFY` |
| **Code ready** | Looker dashboards | A LookML view already mirrors the revenue measures; extend it and deploy to a Looker instance |
| **Next** | Claude for the whole team | Snowflake's managed MCP server with the same read only role for every CSM |
| **Next** | AI eval on every change | Run the 25 golden questions in GitHub Actions so the assistant cannot silently regress |
| **Next** | Weekly Radar in Slack | A scheduled job posts new grow and protect accounts to the Customer Success channel |
| **Planned** | Churn prediction | Add real renewal outcomes, test whether the health score predicts churn, then build a model |
| **Planned** | Real customer matching | Match public providers to CRM account IDs instead of names |
| **Planned** | Drafts with approval | Claude drafts QBR packs and emails from the brief; a person approves before anything is sent |

---

# Technical detail

## What's inside

<img src="docs/img/architecture.jpg" alt="System overview" width="100%">

| Layer | What it gives the team |
|---|---|
| **Approved Measures Register** | 10 approved measures (ARR, NRR, GRR, revenue churn, logo churn, expansion ARR, active accounts, time to go live, account health, adoption), each with one definition, one owner, one source model and one test. 1 deliberately unapproved measure (pipeline coverage) so the AI has something to refuse. |
| **Account Brief mart** | One row per account: ARR now vs 12 months ago, health score, adoption trend, ticket themes, renewal flag, white space modules, and a recommended play (**grow / protect / watch**). |
| **Public market Radar** | Real government data: named residential providers from the August 2026 Star Ratings extract (homes, ratings, staffing pressure, publicly listed customer flag) and AIHW services and places by planning region, 2024 vs 2025. |
| **AI in the pipeline** | Support tickets are tagged by theme and sentiment inside dbt: transparent keyword rules by default, Snowflake `AI_CLASSIFY` on a paid account (`use_cortex: true`), and a frozen set of Claude labels compared against the rules (see below). |
| **AI at the front door** | A Claude skill (`skill/anz-account-brief/SKILL.md`) that answers only from the marts and the register, quotes the definition and owner, asks back on ambiguous terms ("logo or revenue churn?"), and refuses unapproved measures. |
| **AI with proof** | An evaluation harness (`eval/`): 25 golden questions scored for correct value, definition, owner, labelling, ask backs and refusals. **24 of 25 on the first scored run, 25 of 25 after one fix round**; the miss and a data bug it exposed were fixed in the same day (see below). |

## Real vs synthetic (read this first)

<img src="docs/img/data.jpg" alt="Real public data vs synthetic company data" width="100%">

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

## The dbt layers

<img src="docs/img/dbt_layers.jpg" alt="dbt staging, intermediate and marts" width="100%">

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
| 1b | Fresh independent agent reruns Q05 after the fix | **Pass: 25 of 25 overall** |

What the eval found, and the fix:

1. **Register gap (Q05, "How many active customers?")**: the skill correctly refused because "active accounts"
   was not in the Approved Measures Register, but Sales expects a number. Fix: `active_accounts` added to the
   register (owner Chief Customer Officer). The skill was right; the governance was incomplete.
2. **Data bug the AI spotted (Q23)**: Claude flagged two providers with a low staffing share above 100%. Root cause:
   the denominator counted homes with an overall rating, not homes with a staffing rating. Fixed in
   `mart_provider_signals` and locked with a new test, `low_staffing_share_within_0_and_1`.
3. **Register metadata error (Run 1b)**: the revenue measures were listed at region grain, but the mart is one ANZ
   total per month. Grain corrected in the register.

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
