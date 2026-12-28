# Revenue Leakage Analysis

**Where is an online gift shop losing revenue, and which customers should it win back first?**

**Short answer:** revenue looks steady, but customers who bought in Year 1 spent 20% less in Year 2. New customers and website orders hid it.

- Net revenue grew only 1.3% (£9.19m to £9.31m)
- 36% of Year 1 customers (1,530) did not buy in Year 2
- Units sold fell 8%; higher prices made up the difference
- First step: call the seven large accounts that cut their spending and have gone quiet

An Excel workbook repeats the cleaning on its own and matches SQL on all 32 figures compared.

**[Open the live dashboard](https://theia77.github.io/revenue-leakage-analysis/)** (nothing to install)

![Power BI overview page](dashboard/images/overview.png)

## The business problem
The sales manager of a UK online gift shop has to decide where next quarter's effort to keep customers should go. Total sales look healthy, but totals hide customers who leave or spend less. This project follows the same customers across two full years to find where revenue is being lost.

## Key findings
1. **Existing customers spent 20% less.** Year 1's customers went from £8.13m to £6.54m, even after counting those who spent more.
2. **The loss has two halves.** Customers who stopped account for £1.50m, and customers who still order but spend less for £1.60m.
3. **Growth came from price.** Units sold fell 7.9%, while the average price paid for the same products rose 7.7%.
4. **One-order customers rarely stay.** 61% of them were lost, against 7% of those with six or more orders.
5. **Silence is the best warning sign.** 45% to 58% of regular customers quiet for over three times their usual gap then stopped, against 13% to 24% of those ordering on time.
6. **Falls in Ireland and Denmark are account problems.** One customer explains most of Ireland's £91,000 fall, and one explains all of Denmark's £27,000.
7. **Cancellations are not the main problem.** Without orders undone within 24 hours, they are just under 2% of sales in both years.

## Recommendations

| Action | What is at stake |
|---|---|
| Call the seven large accounts that spent less and have gone quiet, then the other 18 large accounts whose spending fell most | The seven spent £183,000 less than the year before; all 25 spent £605,000 less |
| Flag regular customers quiet for three times their usual gap | 337 customers in the June 2011 test, of whom 153 stopped |
| Test a prompt for a second order within 90 days | 899 one-order customers were lost. They spent £304,000 in Year 1 |
| Test a win-back campaign on 100 quiet customers, with half left alone for comparison | £8,000 to £32,000 a year if it recovers 5% to 20% of the revenue likely to go missing (an assumption) |
| Record a customer number on every order | £1.40m of Year 2 sales cannot be traced to a customer |

These amounts show the size of each problem, not what would be won back. The data has no costs, so this is revenue and not profit.

## Data and cleaning
[Online Retail II](https://doi.org/10.24432/C5CG6D) from the UCI Machine Learning Repository (CC BY 4.0): 1,067,371 rows of real sales, December 2009 to December 2011. 1,032,961 rows were kept. The decisions that mattered most:

- **22,523 rows were in both sheets.** Counting them twice would have shown growth of 5.7% instead of 1.3%.
- **A £38,970 typing error was removed.** It had been reversed as a "Manual" entry, so removing manual entries alone would have left it in.
- **Postage, fees and other non-products were left out,** so revenue means product sales.
- **Rows with no customer number were kept in totals** but left out of customer results.

## Data model
One row per invoice line, joined to four dimensions. Every column is explained in the [data dictionary](docs/05_data_dictionary.md).

```mermaid
erDiagram
    dim_customer ||--o{ fact_order_lines : "customer_id"
    dim_product ||--o{ fact_order_lines : "product_code"
    dim_country ||--o{ fact_order_lines : "country"
    dim_date ||--o{ fact_order_lines : "invoice_date"
```

## Read more
- [Problem statement](docs/01_problem_statement.md) and [business questions](docs/02_business_questions.md)
- [Full findings, tests and limits](docs/04_findings.md)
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
