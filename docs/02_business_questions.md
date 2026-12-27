# Business questions

Status: in use. The answers are in [04_findings.md](04_findings.md).

Note: a feasibility check had already shown some overall figures (customers lost, their spending, cancellation value and rates by country). No customer segments, products or timing had been looked at.

| # | Question | Decision it supports |
|---|---|---|
| 1 | How did revenue, orders and average order value change between the two years, and month by month? | How healthy the business looks on the surface |
| 2 | How much of that change came from lost, shrinking, growing and new customers? | Which problem is biggest |
| 3 | Who are the lost customers: big or small, regular or one-time? | Whether losing them matters |
| 4 | Do customers show a warning sign before they stop buying, such as longer gaps or smaller orders? | When to step in |
| 5 | Do new customers come back, and is that getting better or worse? | Whether growth can keep covering the losses |
| 6 | Where do cancellations concentrate: products, countries, customers or a few huge orders? | Whether to fix a process or a few accounts |
| 7 | Which products and countries lost the most revenue, and which customers explain it? | Where to look first |
| 8 | Which 100 customers should be contacted first, and what could winning some back be worth? | The action list |

## How the answers stay fair
- Question 4 uses only what was known before a customer stopped buying.
- Question 8 is tested on earlier data first: would the same rule have picked customers who really did come back or leave?
- Groups with few customers are marked, not ranked.

## Where each tool is used
- **Excel:** first inspection of the raw data and a check of the main totals with PivotTables
- **SQL:** cleaning, data model and all eight questions
- **Power BI:** four pages: Overview, Customers, Products and countries, Win-back list
