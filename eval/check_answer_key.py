"""Dry run, part 1: check every numeric answer in eval/golden_questions.csv against the built marts.

Runs on the local DuckDB build (radar.duckdb). It does not test Claude: it tests the answer key,
so the real eval never marks a correct Claude answer as wrong. Run: python eval/check_answer_key.py
"""
import duckdb

c = duckdb.connect("radar.duckdb", read_only=True)
one = lambda sql: (c.execute(sql).fetchall() or [None])[0]
m = "marts."
latest = f"(select max(month_start) from {m}mart_revenue_metrics_monthly)"
rev = one(f"select arr_aud, active_accounts, nrr_12m, grr_12m, logo_churn_12m, expansion_arr_12m, base_accounts_12m_ago "
          f"from {m}mart_revenue_metrics_monthly where month_start = {latest}")
arr, active, nrr, grr, logo, exp, base_accts = rev
pct = lambda x: round(float(x) * 100, 1) if float(x) <= 1.5 else round(float(x), 1)

checks = [
    ("Q01", "ARR AUD 8.16M", round(float(arr) / 1e6, 2), 8.16),
    ("Q02", "NRR 96.3%", pct(nrr), 96.3),
    ("Q03", "GRR 90.4%", pct(grr), 90.4),
    ("Q04", "Expansion AUD 484K", round(float(exp) / 1e3), 484),
    ("Q05", "52 active accounts", int(active), 52),
    ("Q06", "Logo churn 9.3%", pct(logo), 9.3),
    ("Q06b", "Logo churn base 54 accounts", int(base_accts), 54),
    ("Q07", "Median go live 107.5 days",
     float(one(f"select median(time_to_go_live_days) from {m}mart_account_brief where time_to_go_live_days is not null")[0]), 107.5),
    ("Q08", "14 protect accounts", one(f"select count(*) from {m}mart_account_brief where recommended_play = 'protect'")[0], 14),
]
b = one(f"select round(arr_now / 1000), round(health_score, 1), days_to_renewal, recommended_play "
        f"from {m}mart_account_brief where account_name = 'Bluegum Support Services'")
checks += [
    ("Q20", "Bluegum Support Services ARR 85K", int(b[0]), 85),
    ("Q20b", "Bluegum Support Services health 30.4", float(b[1]), 30.4),
    ("Q20c", "Bluegum Support Services renewal in 32 days", int(b[2]), 32),
    ("Q20d", "Bluegum Support Services play protect", b[3], "protect"),
]
w = one(f"select account_name, round(whitespace_arr_estimate / 1000) from {m}mart_account_brief "
        f"order by whitespace_arr_estimate desc limit 1")
checks += [("Q21", "Biggest white space Bluegum Care Homes", w[0], "Bluegum Care Homes"),
           ("Q21b", "White space about AUD 529K", int(w[1]), 529)]
urgent = [r[0] for r in c.execute(f"select account_name from {m}mart_account_brief where renewal_flag ilike '%urgent%'").fetchall()]
checks += [("Q22", "Only urgent renewal is Bluegum Support Services", urgent, ["Bluegum Support Services"])]
dpg = one(f"select homes from {m}mart_provider_signals where provider_name ilike 'DPG Services%'")
checks += [("Q23", "DPG Services 149 homes", int(dpg[0]) if dpg else None, 149)]
ns = one(f"select home_care_services_2024, home_care_services_2025 from {m}mart_market_regions "
         f"order by home_care_services_change desc limit 1")
top_region = one(f"select acpr_name from {m}mart_market_regions order by home_care_services_change desc limit 1")[0]
checks += [("Q24", "Fastest home care growth Northern Sydney", top_region, "Northern Sydney"),
           ("Q24b", "Northern Sydney 58 to 98", [int(ns[0]), int(ns[1])], [58, 98])]
bc = one(f"select homes, round(avg_overall_rating, 2) from {m}mart_provider_signals where provider_name ilike 'BaptistCare%' "
         f"order by homes desc limit 1")
checks += [("Q25", "BaptistCare 35 homes", int(bc[0]) if bc else None, 35),
           ("Q25b", "BaptistCare average overall 3.86", float(bc[1]) if bc else None, 3.86)]
reg = dict(c.execute(f"select measure_id, owner_role || '|' || status from {m}mart_measures_register").fetchall())
checks += [("Q17", "pipeline_coverage not approved, owner CRO", reg.get("pipeline_coverage"), "Chief Revenue Officer|not_approved"),
           ("Q18", "lifetime value not in register", any("lifetime" in k or "ltv" in k for k in reg), False)]

ok = 0
for qid, label, got, want in checks:
    good = got == want
    ok += good
    print(f"{'PASS' if good else 'FAIL'}  {qid:5} {label:50} got={got}")
print(f"\n{ok} of {len(checks)} answer key checks match the marts")
