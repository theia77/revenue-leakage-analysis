# Data audit and cleaning decisions

Every one of the 1,067,371 raw rows is either kept or given one reason for being left out. `build.py` runs 14 checks and exports nothing if any of them fails.

## What was kept

| Rows | Count | Value (£) |
|---|---:|---:|
| Sale lines | 1,014,990 | 19,660,569 |
| Cancellation lines | 17,971 | -719,663 |
| **Kept in total** | **1,032,961** | **18,940,906** |

## What was left out

| Reason | Rows | Value (£) |
|---|---:|---:|
| Repeated in both sheets | 22,523 | 377,488 |
| Zero price (stock notes and free items) | 5,968 | 0 |
| Postage and carriage | 3,887 | 434,686 |
| Manual entries | 1,403 | -82,936 |
| Discounts | 173 | -12,880 |
| Fees, commission and services | 156 | -264,909 |
| Gift vouchers | 104 | 1,770 |
| Samples | 102 | -6,001 |
| Account adjustments | 70 | 7,566 |
| Test products | 17 | 204 |
| Bad debt adjustments | 6 | -147,614 |
| Known typing error | 1 | 38,970 |

A row that fits two reasons is counted once, under the first that applies.

## Decisions that change the answer

**1. The two sheets overlap.** 1 to 9 December 2010 is in both sheets, and all 22,523 rows match exactly. Those dates fall in Year 2, so counting them twice would show net revenue growing 5.7% instead of the true 1.3%. Sheet 2's copy is kept.

**2. A £38,970 typing error.** Invoice 556444 has 60 picnic baskets at £649.50 each. It was reversed three minutes later, but as a "Manual" entry and not as a product cancellation. Leaving out Manual entries alone would have kept £38,970 of sales that never happened, so this line is left out too.

**3. Identical lines on one invoice are kept.** There are 11,792 such extra lines, worth £54,414 (about 0.3% of revenue). They are often deleted as duplicates. Here, the same product also appears twice on an invoice with *different* quantities about as often (9,005 cases against 9,461 with equal quantities), so repeating a line looks normal in this shop. The file has no line number that could prove it either way.

**4. Quick reversals are marked, not removed.** These are cancellations that undo the same customer, product, price and quantity within 24 hours. They look like order corrections, not lost business.

| | Year 1 | Year 2 |
|---|---:|---:|
| Cancelled product sales (£) | 240,969 | 304,567 |
| of which quick reversals (£) | 61,819 | 123,322 |
| Remaining cancellations (£) | 179,150 | 181,245 |

Cancellations seem to rise 26%, but without quick reversals they rise only about 1%. One order of £77,184, cancelled after 16 minutes, explains most of the gap.

**5. Revenue means product revenue.** Postage, fees, discounts and vouchers are left out. Discounts are not linked to products, so product revenue is overstated by up to £12,880 over the whole period.

## Smaller tidying
- Product codes are in capitals with spaces removed, which joins pairs such as `15056bl` and `15056BL`.
- Some codes look like products but are not. They were found by reading the names: for example, `23444` is "Next Day Carriage".
- Each product has one name: the one used most often.
- Four country names were made standard: EIRE, RSA, USA and Korea.
- 13 customers appear under two countries. The customer table uses the latest; each order keeps its own.

## Limits that remain
- **No customer number on 22% of kept rows.** By value this is 11% of Year 1 sales and 15% of Year 2 sales. Because the share grew, customer results explain only part of the change in total revenue.
- Some early cancellations are for orders placed before the data starts.
- Four lines without a customer number have unlikely prices, such as £1,157 for a car flag. They total about £2,900 and are kept, because nothing shows what the right price was.

## Tables

| Table | One row per | Key |
|---|---|---|
| `fact_order_lines` | line on an invoice | `line_id` |
| `dim_product` | product (4,735) | `product_code` |
| `dim_customer` | customer (5,875, plus 0 for "no customer recorded") | `customer_id` |
| `dim_country` | country (43) | `country` |
| `dim_date` | day | `date` |
