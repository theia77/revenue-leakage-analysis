# Excel check

`revenue_check.xlsx` tests the SQL results. It reads the raw file itself and cleans it with its own Power Query steps, then compares 32 figures with SQL. **All 32 match to the penny.**

Both sides follow the same written rules, so this proves the rules were applied correctly. It does not prove the rules are the right ones; the reasons for those are in [the data audit](../docs/03_data_audit.md).

| Sheet | What it does |
|---|---|
| Check | Excel and SQL figures side by side (SUMIFS, COUNTIFS, LARGE) |
| Invoice data | Cleaned data, one row per invoice, loaded by Power Query |
| Customers | Revenue by year and customer group for each customer |
| Months, Countries, Rows left out | PivotTables, with a chart of the two years by month |
| Customer lookup | Type a customer number to see their figures (XLOOKUP) |
| Rules | Codes that are not products, and the path to the raw file |

The Power Query steps can be read without Excel in [`power_query/`](power_query).

**To refresh:** put your own path to `online_retail_II.xlsx` in cell A4 of the Rules sheet, then choose Data > Refresh All twice (the second pass updates the tables that depend on the first). Loading takes two to three minutes. Excel 2021 or later is needed.
