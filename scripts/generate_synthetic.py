"""Generate the synthetic internal data for ANZ Account Radar.

Everything this script writes is SYNTHETIC. Account names are fictional and are
never real providers. Real public data lives in seeds/public and is never mixed
with these numbers.

Run: python scripts/generate_synthetic.py
Output: seeds/synthetic/*.csv (deterministic, fixed seed)
"""
import csv
import random
from datetime import date, timedelta
from pathlib import Path

random.seed(20261209)
OUT = Path(__file__).resolve().parents[1] / "seeds" / "synthetic"
OUT.mkdir(parents=True, exist_ok=True)

AS_OF = date(2026, 11, 30)
FIRST_MONTH = date(2024, 1, 1)

PREFIX = ["Harbourside", "Banksia", "Southern Cross", "Wattle Grove", "Riverbend", "Bluegum",
          "Coastal", "Ironbark", "Kookaburra", "Saltbush", "Highland", "Lakeside", "Murray Valley",
          "Northern Star", "Paperbark", "Redgum", "Silver Wattle", "Tasman", "Waratah", "Yarra Bend",
          "Bellbird", "Cedar Ridge", "Driftwood", "Eucalypt", "Fernhill", "Golden Plains", "Heritage",
          "Jacaranda", "Limestone Coast", "Mallee"]
SUFFIX = {"home_care": ["Home Care", "Community Care", "Care at Home"],
          "disability": ["Disability Services", "Support Services", "Inclusion"],
          "residential": ["Aged Care", "Living", "Care Homes"],
          "mixed": ["Care Group", "Health and Care", "Community Services"]}
STATES = ["VIC", "NSW", "QLD", "SA", "WA", "TAS", "ACT", "NZ"]
STATE_W = [24, 26, 18, 10, 10, 4, 3, 5]
SEGMENTS = ["home_care", "disability", "residential", "mixed"]
SEG_W = [45, 20, 10, 25]
CSMS = ["CSM Avery", "CSM Brooks", "CSM Chen", "CSM Diaz"]
AES = ["AE Ellis", "AE Fraser", "AE Gupta"]

# module: (annual list price per active client band unit, which segments can buy it)
MODULES = {
    "core_platform": 1.00,
    "family_portal": 0.12,
    "client_intelligence": 0.18,
    "alayaflow_agents": 0.25,
    "ndis_billing": 0.15,
    "residential_clinical": 0.35,
}


def month_start(d):
    return date(d.year, d.month, 1)


def add_months(d, n):
    y, m = divmod(d.month - 1 + n, 12)
    return date(d.year + y, m + 1, 1)


def months_between(a, b):
    return (b.year - a.year) * 12 + (b.month - a.month)


accounts, events, impls, usage, tickets = [], [], [], [], []
used_names = set()

N = 60
for i in range(1, N + 1):
    seg = random.choices(SEGMENTS, SEG_W)[0]
    while True:
        name = f"{random.choice(PREFIX)} {random.choice(SUFFIX[seg])}"
        if name not in used_names:
            used_names.add(name)
            break
    acc_id = f"ACC{i:03d}"
    state = random.choices(STATES, STATE_W)[0]
    size = random.choices(["small", "mid", "large", "enterprise"], [30, 40, 22, 8])[0]
    clients = {"small": random.randint(80, 300), "mid": random.randint(300, 1200),
               "large": random.randint(1200, 4000), "enterprise": random.randint(4000, 12000)}[size]
    signed = add_months(FIRST_MONTH, random.randint(-24, 20))
    go_live_days = int(random.gauss({"small": 75, "mid": 110, "large": 150, "enterprise": 210}[size], 25))
    go_live_days = max(35, go_live_days)
    go_live = signed + timedelta(days=go_live_days)
    contract_start = month_start(go_live)
    renewal = add_months(signed, 36)
    while renewal <= AS_OF:
        renewal = add_months(renewal, 36)
    # profile drives the story the data tells
    profile = random.choices(["healthy", "expanding", "at_risk", "churned"], [45, 25, 20, 10])[0]
    if contract_start >= add_months(AS_OF, -2):
        profile = "healthy"
    accounts.append({
        "account_id": acc_id, "account_name": name, "segment": seg, "state": state,
        "size_band": size, "active_clients": clients, "csm_owner": random.choice(CSMS),
        "ae_owner": random.choice(AES), "contract_signed_date": signed.isoformat(),
        "renewal_date": renewal.isoformat(), "is_synthetic": "true",
    })
    impls.append({"account_id": acc_id, "contract_signed_date": signed.isoformat(),
                  "go_live_date": go_live.isoformat() if go_live <= AS_OF else "",
                  "implementation_status": "live" if go_live <= AS_OF else "in_progress"})

    # base ARR scales with clients served
    base = round(clients * random.uniform(55, 75), -2)
    held = {}
    ev_id = 0

    def ev(month, module, etype, change):
        global_ev = len(events) + 1
        events.append({"event_id": f"EV{global_ev:05d}", "account_id": acc_id, "module": module,
                       "event_type": etype, "effective_month": month.isoformat(),
                       "arr_change_aud": round(change, 2)})

    start = max(contract_start, FIRST_MONTH) if contract_start <= AS_OF else None
    if start is None:
        continue
    held["core_platform"] = base
    ev(contract_start if contract_start >= FIRST_MONTH else FIRST_MONTH, "core_platform", "new", base)
    if random.random() < 0.6:
        amt = round(base * MODULES["family_portal"], -2)
        held["family_portal"] = amt
        ev(contract_start if contract_start >= FIRST_MONTH else FIRST_MONTH, "family_portal", "new", amt)
    if seg in ("disability", "mixed") and random.random() < 0.5:
        amt = round(base * MODULES["ndis_billing"], -2)
        held["ndis_billing"] = amt
        ev(contract_start if contract_start >= FIRST_MONTH else FIRST_MONTH, "ndis_billing", "new", amt)

    span = months_between(start, AS_OF)
    churn_month = None
    if profile == "expanding" and span > 4:
        options = ["client_intelligence", "alayaflow_agents"]
        if seg in ("disability", "mixed") and "ndis_billing" not in held:
            options.append("ndis_billing")
        if seg in ("residential", "mixed"):
            options.append("residential_clinical")
        for mod in random.sample(options, k=min(len(options), random.randint(1, 2))):
            m = add_months(start, random.randint(2, span))
            amt = round(base * MODULES[mod], -2)
            held[mod] = amt
            ev(m, mod, "expansion", amt)
        if random.random() < 0.5:  # seat growth on core
            m = add_months(start, random.randint(2, span))
            amt = round(base * random.uniform(0.08, 0.2), -2)
            held["core_platform"] += amt
            ev(m, "core_platform", "expansion", amt)
    if profile == "at_risk" and span > 6:
        if "family_portal" in held and random.random() < 0.6:
            m = add_months(AS_OF, -random.randint(1, 5))
            ev(m, "family_portal", "contraction", -held.pop("family_portal"))
        else:
            m = add_months(AS_OF, -random.randint(1, 5))
            amt = round(held["core_platform"] * random.uniform(0.1, 0.2), -2)
            held["core_platform"] -= amt
            ev(m, "core_platform", "contraction", -amt)
    if profile == "churned" and span > 8:
        churn_month = add_months(start, random.randint(6, span))
        for mod, amt in list(held.items()):
            ev(churn_month, mod, "churn", -amt)
        held = {}

    # monthly usage: licensed seats vs weekly active users
    seats = max(10, int(clients * random.uniform(0.18, 0.25)))
    for k in range(span + 1):
        m = add_months(start, k)
        if churn_month and m >= churn_month:
            break
        months_left = months_between(m, AS_OF)
        if profile == "healthy":
            rate = random.uniform(0.72, 0.9)
        elif profile == "expanding":
            rate = min(0.97, 0.7 + 0.01 * k + random.uniform(-0.03, 0.03))
        elif profile == "at_risk":
            rate = 0.85 - (0.06 * max(0, 6 - months_left)) + random.uniform(-0.03, 0.03)
        else:  # churned: decline toward churn
            to_churn = months_between(m, churn_month) if churn_month else 12
            rate = 0.45 + 0.04 * min(to_churn, 8) + random.uniform(-0.04, 0.04)
        usage.append({"account_id": acc_id, "usage_month": m.isoformat(), "licensed_seats": seats,
                      "active_users": max(0, int(seats * max(0.05, min(rate, 1.0))))})

    # support tickets with free text
    TEMPL = {
        "billing": ["Support at Home claim rejected by Services Australia, need help with the invoice batch",
                    "Billing export failed again before month end, finance team blocked",
                    "Invoice totals do not match the funding statement for this period",
                    "Participant contribution calculated incorrectly on statements"],
        "rostering": ["Rostering screen very slow when filling vacant visits this morning",
                      "Carers not receiving shift updates on the mobile app",
                      "Visit times changed after publishing the roster, carers confused"],
        "ndis": ["NDIS price guide update not reflected in service bookings",
                 "Plan manager invoices missing NDIS line items"],
        "clinical": ["Care plan template missing the new assessment fields",
                     "Progress notes not syncing from the mobile app"],
        "how_to": ["How do I set up a new service type for restorative care",
                   "Request for training on the family portal for new coordinators",
                   "Can you show us how to build a report of hours by funding stream"],
    }
    POS = [" Thanks for the quick help last time.", " Not urgent.", ""]
    NEG = [" This is the third time this month.", " Our CEO is asking questions.",
           " We are considering other options if this keeps happening.", " Very frustrating."]
    n_t = {"healthy": random.randint(2, 7), "expanding": random.randint(3, 8),
           "at_risk": random.randint(8, 16), "churned": random.randint(8, 14)}[profile]
    for _ in range(n_t):
        if profile in ("at_risk", "churned"):
            topic = random.choices(list(TEMPL), [40, 30, 10, 10, 10])[0]
        else:
            topic = random.choices(list(TEMPL), [15, 15, 10, 10, 50])[0]
        if topic == "ndis" and seg not in ("disability", "mixed"):
            topic = "how_to"
        last = churn_month if churn_month else AS_OF
        days = max(1, (last - start).days)
        if profile == "at_risk":
            created = AS_OF - timedelta(days=random.randint(1, 120))
        else:
            created = start + timedelta(days=random.randint(0, days))
        text = random.choice(TEMPL[topic])
        text += random.choice(NEG) if profile in ("at_risk", "churned") and random.random() < 0.6 else random.choice(POS)
        tickets.append({"ticket_id": f"TK{len(tickets) + 1:05d}", "account_id": acc_id,
                        "created_date": created.isoformat(), "ticket_text": text,
                        "status": "closed" if created < AS_OF - timedelta(days=14) else random.choice(["open", "closed"])})


def write(name, rows):
    with open(OUT / f"{name}.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        w.writeheader()
        w.writerows(rows)
    print(f"{name}: {len(rows)} rows")


write("synthetic_accounts", accounts)
write("synthetic_subscription_events", events)
write("synthetic_implementations", impls)
write("synthetic_usage_monthly", usage)
write("synthetic_tickets", tickets)
