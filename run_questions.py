"""Run the business questions and save each result as a CSV in results/.

Needs build.py to have been run first. Add names to run only some: run_questions.py q3 q8
"""
import os
import re
import sys
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parent


def main() -> None:
    os.chdir(ROOT)
    Path("results").mkdir(exist_ok=True)
    con = duckdb.connect("data/processed/retail.duckdb")
    con.execute(Path("sql/05_analysis_views.sql").read_text(encoding="utf-8"))
    wanted = tuple(sys.argv[1:])
    for path in sorted(Path("sql/questions").glob("q*.sql")):
        if wanted and not path.name.startswith(wanted):
            continue
        parts = re.split(r"^-- name: (\w+)\s*$", path.read_text(encoding="utf-8"), flags=re.M)
        for name, query in zip(parts[1::2], parts[2::2]):
            query = re.sub(r"--[^\n]*", "", query).split(";")[0]  # comments may contain a semicolon
            con.execute(f"COPY ({query}\n) TO 'results/{name}.csv' (HEADER)")
            print("saved", f"results/{name}.csv")


if __name__ == "__main__":
    main()
