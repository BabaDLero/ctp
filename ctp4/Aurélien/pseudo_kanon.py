"""Demonstrate keyed email pseudonyms and k-anonymity on ShopFast data.

Set SHOPFAST_HMAC_KEY outside the source tree before running this exercise.
"""
import hashlib
import hmac
import os
import re
from pathlib import Path

import pandas as pd

DATA_DIR = Path(__file__).resolve().parent / "shopfast-kit" / "data"
if not (DATA_DIR / "customers.csv").is_file():
    DATA_DIR = Path(__file__).resolve().parent.parent / "shopfast-kit" / "data"
if not (DATA_DIR / "customers.csv").is_file():
    DATA_DIR = Path(__file__).resolve().parent.parent / "install" / "shopfast-kit" / "data"
OUTPUT_DIR = Path(__file__).resolve().parent
c = pd.read_csv(DATA_DIR / "customers.csv", dtype=str).drop_duplicates()
c["email"] = c["email"].str.strip().str.lower()
c = c[c["email"].notna() & c["email"].ne("")].copy()

# ---------- Part A ----------
c["email_sha256"] = c["email"].map(lambda e: hashlib.sha256(e.encode()).hexdigest())
secret = os.environ.get("SHOPFAST_HMAC_KEY")
if not secret:
    raise RuntimeError("Set SHOPFAST_HMAC_KEY in the environment; never put the key in source control.")
key = secret.encode("utf-8")
c["email_hmac"] = c["email"].map(
    lambda e: hmac.new(key, e.encode("utf-8"), hashlib.sha256).hexdigest()
)

leaked = pd.read_csv(DATA_DIR / "marketing_campaign_export.csv", dtype=str)
leaked_emails = leaked["email"].dropna().str.strip().str.lower()
lookup = {hashlib.sha256(e.encode()).hexdigest() for e in leaked_emails if e}
reid_plain = c["email_sha256"].isin(lookup).sum()
reid_hmac = c["email_hmac"].isin(lookup).sum()
print(f"Part A - leaked email dictionary ({len(lookup)} unique emails): plain SHA-256 re-identifies {reid_plain} rows.")
print(f"Part A - same dictionary without the secret: HMAC re-identifies {reid_hmac} rows.")

# ---------- Part B ----------
c["birth_year"] = c["birth_date"].map(lambda v: int(re.search(r"(\d{4})", str(v)).group(1)) if re.search(r"(\d{4})", str(v)) else None)
initial_qi = ["postal_code", "birth_year", "loyalty_tier"]
initial_k = c.groupby(initial_qi, dropna=False)["customer_id"].transform("count")
print(f"Part B - {int((initial_k == 1).sum())}/{len(c)} rows are unique on {initial_qi}.")

generalised = c.copy()
generalised["postal_code"] = generalised["postal_code"].fillna("").str[:2]
generalised["birth_decade"] = (generalised["birth_year"] // 10) * 10
department_qi = ["postal_code", "birth_decade", "loyalty_tier"]
department_k = generalised.groupby(department_qi, dropna=False)["customer_id"].transform("count")
print(f"Part B1 - department + decade: {int((department_k == 1).sum())} unique; "
      f"{int((department_k < 5).sum())} rows remain in groups smaller than 5.")

country_qi = ["country", "birth_decade", "loyalty_tier"]
country_k = generalised.groupby(country_qi, dropna=False)["customer_id"].transform("count")
suppressed = generalised.loc[country_k < 5]
released = generalised.loc[country_k >= 5, country_qi].copy()
released.to_csv(OUTPUT_DIR / "pseudo_kanon_export.csv", index=False)
print(f"Part B2 - country + decade: {int((country_k == 1).sum())} unique; "
      f"{int((country_k < 5).sum())} rows in groups smaller than 5.")
print(f"Part B3 - suppressed {len(suppressed)} of {len(c)} rows; "
      f"{len(released)} rows remain in the generalised export.")
