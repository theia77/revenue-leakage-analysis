"""Run the SQL scripts in order, check the result and export the model.

    python build.py              full build from the Excel file
    python build.py --skip-load  reuse the rows already loaded
"""
import os
import sys
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "data" / "processed"
TABLES = ["fact_order_lines", "dim_product", "dim_customer", "dim_country", "dim_date"]


def main() -> int:
    os.chdir(ROOT)
    OUT.mkdir(exist_ok=True)
    con = duckdb.connect(str(OUT / "retail.duckdb"))
    con.execute("SET memory_limit = '1GB'")

    scripts = ["01_load_raw.sql", "02_clean.sql", "03_model.sql"]
    if "--skip-load" in sys.argv:
        scripts.pop(0)
    for name in scripts:
        print("running", name)
        con.execute((ROOT / "sql" / name).read_text(encoding="utf-8"))

    failed = 0
    for name, found, expected in con.execute((ROOT / "sql" / "04_checks.sql").read_text(encoding="utf-8")).fetchall():
        ok = found == expected
        failed += not ok
        print(f"{'PASS' if ok else 'FAIL'}  {name}: {found} (expected {expected})")
    if failed:
        print(f"{failed} check(s) failed; nothing exported")
        return 1

    for table in TABLES:
        con.execute(f"COPY {table} TO 'data/processed/{table}.parquet' (FORMAT parquet)")
    print("exported", ", ".join(TABLES))
    return 0


if __name__ == "__main__":
    sys.exit(main())
