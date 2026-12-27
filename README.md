# Revenue Leakage Analysis

**Where is an online gift shop losing revenue, and which customers should it win back first?**

**Short answer:** revenue looks steady, but customers who bought in Year 1 spent 20% less in Year 2. New customers and website orders hid it.

- Net revenue grew only 1.3% (£9.19m to £9.31m)
- 36% of Year 1 customers (1,530) did not buy in Year 2
- Units sold fell 8%; higher prices made up the difference
- First step: call the seven large accounts that cut their spending and have gone quiet

An Excel workbook repeats the cleaning on its own and matches SQL on all 32 figures compared.

**See the dashboard:** download [dashboard/index.html](dashboard/index.html) and open it in any browser. One file, nothing to install.

![Power BI overview page](dashboard/images/overview.png)

- [Problem statement](docs/01_problem_statement.md)
- [Business questions](docs/02_business_questions.md)
- [Findings and recommendations](docs/04_findings.md)
- [Data audit and cleaning decisions](docs/03_data_audit.md)
- [Power BI report](dashboard/README.md), with pictures of all four pages
- [Excel check](excel/README.md)
- [Data source](data/README.md)

Tools: Excel, SQL (DuckDB), Power BI.

## Rebuild the data

```
pip install -r requirements.txt
python build.py
python run_questions.py
python dashboard/build_report.py
python dashboard/build_html.py
```

This loads the Excel file, runs the scripts in `sql/` in order, checks the result and writes the tables to `data/processed/`. The second script answers the questions in `sql/questions/` and saves each result in `results/`. The third writes the Power BI report, and the last writes the browser version from the same tables.
