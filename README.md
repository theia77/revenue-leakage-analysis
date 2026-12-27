# Revenue Leakage Analysis

**Where is an online gift shop losing revenue, and which customers should it win back first?**

**Short answer:** the biggest leak is not customers leaving. It is large customers who stay and spend less.

- Net revenue grew only 1.3% (£9.19m to £9.31m)
- 1,530 lost customers took away £1.04m; 1,587 shrinking customers took away £2.05m
- 25 accounts alone fell by £605,000, so they should be contacted first

Status: the SQL analysis is done. The Excel check and Power BI report are next.

- [Problem statement](docs/01_problem_statement.md)
- [Business questions](docs/02_business_questions.md)
- [Findings and recommendations](docs/04_findings.md)
- [Data audit and cleaning decisions](docs/03_data_audit.md)
- [Data source](data/README.md)

Tools: Excel, SQL (DuckDB), Power BI.

## Rebuild the data

```
pip install -r requirements.txt
python build.py
python run_questions.py
```

This loads the Excel file, runs the scripts in `sql/` in order, checks the result and writes the tables to `data/processed/`. The second script answers the questions in `sql/questions/` and saves each result in `results/`.
