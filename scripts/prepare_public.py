"""Convert the three REAL public files into CSV seeds (no values changed).

Inputs  (raw_public/, downloaded from AIHW GEN and health.gov.au):
  curf_providers-of-aged-care_2025.xlsx                      AIHW services and places CURF, 30 June 2025
  curf_providers-services-and-places-in-aged-care-2024.xlsx  AIHW services and places CURF, 30 June 2024
  star-ratings-quarterly-data-extract-august-2026.xlsx       Star Ratings quarterly extract, August 2026
Outputs (seeds/public/): public_services_places.csv, public_star_ratings.csv
"""
import csv
from pathlib import Path
import openpyxl

ROOT = Path(__file__).resolve().parents[1]
RAW, OUT = ROOT / "raw_public", ROOT / "seeds" / "public"
OUT.mkdir(parents=True, exist_ok=True)


def clean(v):
    if v is None:
        return ""
    s = str(v).strip()
    return "" if s in {"–", "-", "—", "n.p.", "np"} else s


def sheet_rows(path, sheet):
    ws = openpyxl.load_workbook(path, read_only=True)[sheet]
    rows = ws.iter_rows(values_only=True)
    header = [str(h).strip() for h in next(rows)]
    for r in rows:
        if r and any(c is not None for c in r):
            yield dict(zip(header, (clean(c) for c in r)))


# 1. Services and places, both years stacked (de-identified: no provider names in the CURF)
cols = ["YEAR", "STATE", "ACPR_CODE_2018", "ACPR_NAME_2018", "RA_NAME_2016", "MMM_CODE_2019",
        "MMM_NAME_2019", "PROGRAM_TYPE", "ORGANISATION_TYPE", "SERVICE_SIZE", "OPERATIONAL_PLACES"]
n = 0
with open(OUT / "public_services_places.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow([c.lower() for c in cols])
    for fname, sheet in [("curf_providers-services-and-places-in-aged-care-2024.xlsx", "CURF_SERVICES_2024"),
                         ("curf_providers-of-aged-care_2025.xlsx", "SERVICE_CURF")]:
        for r in sheet_rows(RAW / fname, sheet):
            w.writerow([r.get(c, "") for c in cols]); n += 1
print("public_services_places:", n)

# 2. Star Ratings, one row per residential aged care home (named providers)
src = {"Reporting Period": "reporting_period", "Service Name": "service_name", "Provider Name": "provider_name",
       "Service Suburb": "service_suburb", "Purpose": "purpose", "Aged Care Planning Region": "acpr_name",
       "State/Territory": "state", "MMM Region": "mmm_region", "MMM Code": "mmm_code", "Size": "size",
       "Overall Star Rating": "overall_rating", "Residents' Experience rating": "residents_experience_rating",
       "Compliance rating": "compliance_rating", "Staffing rating": "staffing_rating",
       "Quality Measures rating": "quality_measures_rating"}
n = 0
with open(OUT / "public_star_ratings.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(src.values())
    for r in sheet_rows(RAW / "star-ratings-quarterly-data-extract-august-2026.xlsx", "Star Ratings"):
        w.writerow([r.get(k, "") for k in src]); n += 1
print("public_star_ratings:", n)
