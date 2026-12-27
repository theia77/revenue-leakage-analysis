# Problem statement

Status: in use. Definitions were tightened after the data audit; see the note under the table.

## Business problem
Total sales can look healthy while revenue is being lost underneath. Customers leave, remaining customers spend less, and orders are cancelled, but new customers hide it. Management needs to see each loss separately to know what to fix.

## Stakeholder and decision
**Stakeholder:** the sales and customer manager of a UK online gift shop. Many of its customers are wholesalers.

**Decision:** where should next quarter's retention effort go, and which customers should be contacted first?

## Periods compared
| Period | Dates |
|---|---|
| Year 1 | 1 December 2009 to 30 November 2010 |
| Year 2 | 1 December 2010 to 30 November 2011 |

Both are full years, so seasonal sales compare fairly. The last nine days of data (1 to 9 December 2011) are left out of yearly comparisons.

## Definitions

| Term | Definition |
|---|---|
| Sales | Quantity x price on product lines that are not cancellations |
| Net revenue | Sales minus cancellations |
| Bought in a year | Net revenue above zero in that year |
| **Lost customer** | Bought in Year 1, did not buy in Year 2 |
| **Shrinking customer** | Bought in both years, spent less in Year 2 |
| Growing customer | Bought in both years, spent the same or more in Year 2 |
| New customer | Bought in Year 2, did not buy in Year 1 |
| **Revenue leakage** | Year 1 revenue of lost customers, plus the fall in spending of shrinking customers, plus cancelled sales. Each part is always shown separately |
| Cancellation rate | Cancelled value / sales value |

**Change after the audit:** "bought" now means net revenue above zero. A customer whose only Year 2 orders were fully cancelled did not really buy. This moves 7 Year 1 customers into "lost"; 8 others, who cancelled everything they ordered in Year 1, no longer count as lost because they never really bought.

Two parts can overlap, because a cancelled order also lowers a customer's spending. The parts will be separated before any total is given.

## Main measures
1. Revenue leakage in pounds, by part
2. Share of Year 1 customers and revenue lost
3. Net revenue, orders and average order value, by month and year
4. Cancellation rate by product, country and customer
5. Revenue at stake among the customers recommended for win-back

## Known limits
- **No cost data.** This measures revenue, not profit.
- **No customer ID on 22% of rows after cleaning.** These count in total sales but not in customer results.
- "Lost" means no recorded purchase in Year 2. The data does not say why.
- A customer first seen in Year 2 may have bought before December 2009.
- One shop, 2009 to 2011. The method carries over to other businesses; the numbers may not.
- Any win-back value is an estimate and will be shown as a range with its assumptions.
