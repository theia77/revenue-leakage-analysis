# Findings

**Revenue grew 1.3%, but that hides a problem: customers who bought in Year 1 spent 20% less in Year 2.** New customers and website orders filled the gap. The shop also sold 8% fewer units, at higher prices.

**Recommendation:** make keeping existing customers the priority. Start with the seven large accounts that have both cut their spending and gone quiet, then the other 18 large accounts whose spending fell most. Test a win-back campaign on a small scale before paying for a full one.

Every figure comes from `run_questions.py` and is saved in `results/`. Total revenue, revenue by year and the customer groups in question 2 were also recomputed from the raw rows with separate pandas code, and matched.

## 1. Did revenue grow?
Barely. Net revenue went from £9.19m to £9.31m (+1.3%). Orders fell 4.0% (19,687 to 18,899), while the average order rose 5.6% (£476 to £502). Revenue was down on the year before in each of the first five months, most of all in April (-24%), and recovered from May.

The growth came from price, not volume. Units sold fell 7.9%, while the average price paid for the same products rose 7.7%. Part of that price rise is a change in who buys: sales with no customer recorded are mostly website orders at about twice the usual price. Among known customers alone, units fell 10.6% and prices rose 4.8%.

## 2. What is behind the change?

| Customer group | Customers | Year 1 (£) | Year 2 (£) | Change (£) |
|---|---:|---:|---:|---:|
| Lost | 1,530 | 1,036,405 | -4,156 | -1,040,561 |
| Shrinking | 1,587 | 4,761,088 | 2,708,476 | -2,052,612 |
| Growing | 1,107 | 2,331,220 | 3,833,554 | +1,502,334 |
| New | 1,585 | -2,071 | 1,369,557 | +1,371,628 |
| No customer recorded | | 1,063,321 | 1,403,715 | +340,393 |

66 customers with no net purchase in either year are left out of the table.

The first three rows are everyone who bought in Year 1. Together they went from £8.13m to £6.54m, so **the shop kept 80% of their revenue**. This is the main result, because it counts the growing customers as well as the falling ones.

The £2.05m for shrinking customers should not be quoted alone. In any business some customers go up and others down, and growing customers offset £1.50m of it. Part of it also belongs to customers who had really left:

| Status at the end of Year 2 | Customers | Fall (£) |
|---|---:|---:|
| Lost: did not buy in Year 2 | 1,530 | 1,040,561 |
| Stopped during Year 2 (no order in the last six months) | 383 | 456,895 |
| Still ordering, spending less | 1,204 | 1,595,717 |

So the loss is split about evenly between customers who stopped (£1.50m) and customers who still order but spend less (£1.60m).

Cancellations by everyone else add £117,000. The two larger parts already include their own cancellations, so nothing is counted twice.

## 3. Who are the lost customers?
Mostly small and occasional. 61% of one-order customers were lost, against 7% of those with six or more orders. The bottom half by spend makes up 1,125 of the 1,530 lost customers but only £314,000 of the £1.04m.

Large customers account for the most pounds, but not more than their share. The top 10% brought in 59% of Year 1 revenue and 49% of the falls. The middle 40% did worst for their size: 33% of revenue, 39% of the falls, and a net drop of 26%.

## 4. Is there a warning sign?
Yes: silence compared with the customer's own habit. Share of customers with 3+ orders who then placed no order for six months:

| Quiet for | From Dec 2010 | From Jun 2011 |
|---|---:|---:|
| Up to their usual gap | 24% | 13% |
| Over 3 times their usual gap | 58% | 45% |

Falling sales were a weaker and less consistent sign, until sales stopped altogether. This is a pattern, not proof of a cause.

## 5. Do new customers come back?
About 40% order again within 90 days. The rate did not move: 40.6% for summer 2010 and 40.1% for summer 2011. Winter starters returned least (29%). "New" here includes customers returning after 180 days or more, because older history is not in the data.

## 6. Where do cancellations concentrate?
There is no sign of one broken process. Without quick reversals, cancellations were £179,000 and £181,000, just under 2% of sales. High country rates come from single customers: customer 12454 explains £12,361 of Spain's £12,910.

Some cancellations are only corrected invoices. In Year 2, 24% of the value cancelled by known customers was for products the same customer bought again within 24 hours. The largest (£22,998, customer 15749) was invoiced again 12 minutes later.

## 7. Which countries and products fell most?
- **Ireland fell £91,000 (-26%)**, of which £70,000 is customer 14156. **Denmark fell £27,000**, all of it explained by customer 13902. These are account problems, not market problems.
- **The UK fell 0.7%.** Australia (+£108,000) and France (+£64,000) grew most.
- **1,329 products had no sale in the last six months of Year 2**, taking away £1.13m. Products first sold in Year 2 brought in £1.93m. The range turns over quickly.
- The largest product fall is the White Hanging Heart T-Light Holder (-£55,000), spread over many customers.

## 8. Who should be contacted first?

**First: large accounts whose spending fell, in `results/q8_shrinking_accounts.csv`.** The 25 on the list spent £605,000 less than the year before. Seven of them (£183,000 of the fall) have also been quiet for over 90 days, so they come first: 16754, 17850, 13093, 13802, 15768, 13564 and 15808. Customer 16754 spent £52,690 in Year 1 and has not ordered since 2 December 2010.

**A big fall does not by itself mean a customer is leaving.** I tested this on the 25 largest falls between the first halves of the two years. In the second half those customers were only 9.5% down on the year before, about the same as everyone else (12.4% down), and 11 of the 25 had recovered fully. That is why quiet accounts come first, and why the £605,000 is not a sum that phone calls would win back.

**Second: the 100 quiet customers in `results/q8_list.csv`.** The rule was fixed in advance: at least two orders in 12 months, then quiet for over 90 days and over twice their usual gap, ranked by revenue. The rule counts quiet days up to 1 December 2011; the list shows them up to 9 December, the last day of data.

The same rule was tried on 1 December 2010 to see what happened next:

| Group | Customers | Never came back in 12 months | Revenue against the year before |
|---|---:|---:|---:|
| Top 100 picked by the rule | 100 | 45% | 31% |
| Not flagged, 2+ orders | 2,408 | 19% | 83% |

So the rule does find customers at risk. It also shows that 55% return with no campaign on record, so their sales must not be credited to one.

| If a campaign recovers | Extra revenue a year |
|---:|---:|
| 5% of the revenue likely to go missing | £8,000 |
| 10% | £16,000 |
| 20% | £32,000 |

The recovery rates are assumptions. No past campaign is recorded in the data. To measure a real one, contact a random half of the list and compare it with the other half.

## What to do

| Action | Why |
|---|---|
| Call the seven large, quiet accounts, then the other 18 | Their spending fell most. The seven have also gone quiet, which is the sign that held up in testing. 25 calls cost little |
| Flag any regular customer quiet for three times their usual gap | They stopped at two to four times the rate of customers ordering on time |
| Prompt a second order within 90 days of a first | 61% of one-order customers were lost, and the return rate has not improved. Whether a prompt helps needs a test |
| Record a customer number on every order | 15% of Year 2 sales cannot be traced to a customer |
| Give corrected invoices their own code | They inflate the cancellation figures |

## Limits
- This is revenue, not profit. There is no cost data.
- The data shows who left, not why.
- There are only two years, so nothing here says whether keeping 80% of revenue is normal for this shop.
- The backtest covers one year, and with 100 customers the 45% could reasonably be anywhere from 35% to 55%.
- Some "lost" customers may have carried on without a customer number. This is unlikely to explain much: about 70% of unrecorded sales are website orders at about twice the price known customers pay.
- The file does not say whether prices include VAT or whether any campaign was running.
- Two "orders" can be one corrected invoice. Customer 15749, first on the win-back list, really placed one £21,536 order.

## Do the results depend on my choices?

| Version | Revenue growth | Customers lost | Year 1 customers' revenue kept |
|---|---:|---:|---:|
| As published | 1.3% | 36.2% | 80.4% |
| Identical invoice lines removed | 1.5% | 36.2% | 80.6% |
| UK only | -0.7% | 36.7% | 77.4% |
| Without the 25 biggest customers | 1.2% | 36.4% | 74.9% |

The main result holds in every version. The checks are in `sql/questions/q9_challenges.sql`.
