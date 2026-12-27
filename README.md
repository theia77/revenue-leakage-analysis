# Revenue Leakage Analysis

**Where is an online gift shop losing revenue, and which customers should it win back first?**

Status: the data is audited, cleaned and modelled. The eight business questions are next.

- [Problem statement](docs/01_problem_statement.md)
- [Business questions](docs/02_business_questions.md)
- [Data audit and cleaning decisions](docs/03_data_audit.md)
- [Data source](data/README.md)

Tools: Excel, SQL (DuckDB), Power BI.

## Rebuild the data

```
pip install -r requirements.txt
python build.py
```

This loads the Excel file, runs the scripts in `sql/` in order, checks the result and writes the tables to `data/processed/`.
