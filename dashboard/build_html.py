"""Write the browser version of the report: dashboard/index.html, one file, nothing to install.

    python dashboard/build_html.py

Reads the tables that build_report.py exports, so run that first.
"""
import json
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parent.parent
P = (ROOT / "data" / "processed").as_posix()
SALES = f"""(SELECT s."Customer ID" AS cid, s."Product code" AS code, s."Country" AS country, s."Invoice" AS inv, s."Line type" AS kind,
    s."Quick reversal" AS quick, s."Amount" AS amt, d."Business year" AS yr, d."Month order" AS mon
    FROM '{P}/report_sales.parquet' s JOIN '{P}/report_dates.parquet' d ON s."Date" = d."Date")"""
Y1, Y2 = "sum(amt) FILTER (yr = 'Year 1')", "sum(amt) FILTER (yr = 'Year 2')"


def main():
    con = duckdb.connect()
    con.execute(f"CREATE TEMP TABLE s AS SELECT * FROM {SALES}")

    def rows(sql):
        return [list(r) for r in con.execute(sql).fetchall()]

    countries = [r[0] for r in rows("SELECT country FROM s GROUP BY 1 ORDER BY 1")]
    con.execute("CREATE TEMP TABLE c AS SELECT country, row_number() OVER (ORDER BY country) - 1 AS k FROM (SELECT DISTINCT country FROM s)")
    data = {
        "countries": countries,
        # country, year (1 or 2), month 1 = December, net revenue in pounds
        "months": rows("SELECT k, CAST(right(yr, 1) AS INT), mon, round(sum(amt), 2) FROM s JOIN c USING (country) WHERE yr IN ('Year 1', 'Year 2') GROUP BY ALL ORDER BY ALL"),
        # country, year, orders, value sold, value cancelled (orders undone within 24 hours left out, as in the report)
        "orders": rows("""SELECT k, CAST(right(yr, 1) AS INT), count(DISTINCT inv) FILTER (kind = 'sale'), round(coalesce(sum(amt) FILTER (kind = 'sale'), 0), 2),
            round(coalesce(-sum(amt) FILTER (kind = 'cancellation'), 0), 2) FROM s JOIN c USING (country)
            WHERE yr IN ('Year 1', 'Year 2') AND NOT quick GROUP BY ALL ORDER BY ALL"""),
        # customer, country, group 1-6, size band 1-4, orders band 1-5, Year 1, Year 2
        "customers": rows(f"""SELECT cid, k, any_value("Group order"), any_value("Size order"), any_value("Orders order"), round(coalesce({Y1}, 0), 2), round(coalesce({Y2}, 0), 2)
            FROM s JOIN c USING (country) JOIN '{P}/report_customers.parquet' u ON u."Customer ID" = cid GROUP BY cid, k ORDER BY cid, k"""),
        "warning": rows(f"""SELECT "Quiet for", "Checked", "Customers", "Stopped" FROM '{P}/report_warning.parquet' ORDER BY "Quiet order", "Checked" """),
        "shrinking": rows(f"""SELECT "Priority", "Call", "Customer", "Country", "Year 1", "Year 2", "Fall", strftime("Last order", '%-d %b %Y'), "Days quiet" FROM '{P}/report_shrinking.parquet' ORDER BY 1"""),
        "quiet": rows(f"""SELECT "Priority", "Customer", "Country", "Last 12 months", strftime("Last order", '%-d %b %Y'), "Days quiet", "Usual gap" FROM '{P}/report_quiet.parquet' ORDER BY 1"""),
    }
    products = rows(f"""SELECT "Product code", "Product" FROM '{P}/report_products.parquet' WHERE "Product code" IN (SELECT code FROM s WHERE yr IN ('Year 1', 'Year 2')) ORDER BY 1""")
    index = {code: i for i, (code, _) in enumerate(products)}
    data["products"] = [name for _, name in products]
    # product, country, customer group, Year 1, Year 2
    data["sales"] = [[index[r[0]], *r[1:]] for r in rows(f"""SELECT code, k, "Group order", round(coalesce({Y1}, 0), 2) AS a, round(coalesce({Y2}, 0), 2) AS b
        FROM s JOIN c USING (country) JOIN '{P}/report_customers.parquet' u ON u."Customer ID" = cid
        WHERE yr IN ('Year 1', 'Year 2') GROUP BY ALL HAVING a <> 0 OR b <> 0 ORDER BY ALL""")]
    text = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    page = (ROOT / "dashboard" / "template.html").read_text(encoding="utf-8").replace("/*DATA*/null", text)
    out = ROOT / "dashboard" / "index.html"
    out.write_text(page, encoding="utf-8", newline="\n")
    print(f"dashboard/index.html: {out.stat().st_size / 1e6:.1f} MB, {len(data['customers']):,} customer rows, {len(data['sales']):,} product rows")


if __name__ == "__main__":
    main()
