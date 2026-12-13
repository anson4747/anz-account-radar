"""Score the eval after filling eval/score_sheet.csv with y/n (or 1/0) per run.

A question passes only if all 3 runs pass every applicable check (blank = not applicable).
Run: python eval/score.py
"""
import csv
from collections import defaultdict

CHECKS = ["correct_value_or_behaviour", "definition_quoted", "owner_named",
          "synthetic_or_source_labelled", "same_as_run_1"]
yes = lambda v: v.strip().lower() in {"y", "yes", "1", "true"}
filled = lambda v: v.strip() not in {"", "n/a"}

runs = defaultdict(list)
for r in csv.DictReader(open("eval/score_sheet.csv")):
    runs[r["qid"]].append(r)

passed, failed, unscored = [], [], []
for qid, rs in runs.items():
    vals = [r[c] for r in rs for c in CHECKS if filled(r[c])]
    if not vals:
        unscored.append(qid)
    elif all(yes(v) for v in vals):
        passed.append(qid)
    else:
        failed.append(qid)

scored = len(passed) + len(failed)
print(f"Passed {len(passed)} of {scored} scored questions across 3 runs each")
if failed:
    print("Failed:", ", ".join(failed))
if unscored:
    print("Not yet scored:", ", ".join(unscored))
