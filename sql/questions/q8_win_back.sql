-- Q8. Which 100 customers should be contacted first, and what could it be worth?
-- Rule, fixed before looking at its results:
--   2+ order days in the last 12 months, quiet for over 90 days AND for over twice
--   their own usual gap; then the 100 with the highest net revenue in those 12 months.

-- The rule applied a year earlier, against what those customers then did.
-- No win-back campaign is recorded, so this is what happens without one.
-- name: q8_backtest
WITH s AS (
    SELECT *, (orders_12m >= 2 AND days_quiet > 90 AND days_quiet > 2 * usual_gap) AS flagged
    FROM customer_snapshot(DATE '2010-12-01')
),
r AS (
    SELECT s.*, coalesce(n.net, 0) AS next_net, coalesce(n.ordered, false) AS came_back,
        row_number() OVER (PARTITION BY flagged ORDER BY net_12m DESC, customer_id) AS rn
    FROM s LEFT JOIN (
        SELECT customer_id, sum(amount) AS net, bool_or(line_type = 'sale' AND NOT is_quick_reversal) AS ordered
        FROM fact_order_lines WHERE invoice_date >= DATE '2010-12-01' AND invoice_date < DATE '2011-12-01' GROUP BY 1) n USING (customer_id)
),
g AS (
    SELECT 1 AS sort, 'Top 100 picked by the rule' AS grp, * FROM r WHERE flagged AND rn <= 100
    UNION ALL SELECT 2, 'Other customers flagged by the rule', * FROM r WHERE flagged AND rn > 100
    UNION ALL SELECT 3, 'Not flagged, 2+ orders', * FROM r WHERE NOT flagged AND orders_12m >= 2
    UNION ALL SELECT 4, 'Not flagged, top 100 by revenue', * FROM r WHERE NOT flagged AND rn <= 100
)
SELECT sort, grp, count(*) AS customers, round(sum(net_12m), 0) AS revenue_before, round(sum(next_net), 0) AS revenue_next_12m,
    round(100 * sum(next_net) / sum(net_12m), 1) AS revenue_kept_pct,
    count(*) FILTER (NOT came_back) AS never_came_back,
    round(100.0 * count(*) FILTER (NOT came_back) / count(*), 1) AS never_came_back_pct
FROM g GROUP BY 1, 2 ORDER BY 1;

-- Today's list. Anyone who ordered on 1 to 9 December 2011 is taken off.
-- name: q8_list
WITH s AS (
    SELECT * FROM customer_snapshot(DATE '2011-12-01')
    WHERE orders_12m >= 2 AND days_quiet > 90 AND days_quiet > 2 * usual_gap
      AND customer_id NOT IN (SELECT customer_id FROM order_days WHERE order_date >= DATE '2011-12-01')
)
SELECT row_number() OVER (ORDER BY net_12m DESC, customer_id) AS priority, customer_id, latest_country AS country,
    round(net_12m, 0) AS net_revenue_12m, orders_12m AS order_days, last_order,
    -- shown up to the last day of data, while the rule itself uses 1 December
    DATE '2011-12-09' - last_order AS days_quiet, round(usual_gap, 0) AS usual_gap_days
FROM s JOIN dim_customer USING (customer_id)
ORDER BY priority LIMIT 100;

-- What the list could be worth. The backtest gives the share of revenue that comes
-- back with no campaign; the recovery rates are assumptions, not measurements.
-- name: q8_value
WITH b AS (SELECT revenue_kept_pct / 100 AS kept FROM read_csv('results/q8_backtest.csv') WHERE sort = 1),
l AS (SELECT sum(net_revenue_12m) AS revenue FROM read_csv('results/q8_list.csv'))
SELECT rate AS assumed_recovery_pct, round(revenue, 0) AS list_revenue_12m, round(revenue * (1 - kept), 0) AS likely_missing_next_12m,
    round(revenue * (1 - kept) * rate / 100, 0) AS extra_revenue
FROM b, l, (VALUES (5), (10), (20)) AS r(rate) ORDER BY rate;

-- Not a win-back list: large customers who still buy but bought much less. These
-- need an account manager's call, and are ranked by the size of the fall.
-- name: q8_shrinking_accounts
SELECT row_number() OVER (ORDER BY y1_net - y2_net DESC, customer_id) AS priority, customer_id, latest_country AS country,
    round(y1_net, 0) AS year_1, round(y2_net, 0) AS year_2, round(y1_net - y2_net, 0) AS fall, last_order_date,
    DATE '2011-12-09' - last_order_date AS days_quiet  -- the data ends on 9 December 2011
FROM customer_groups JOIN dim_customer USING (customer_id)
WHERE customer_group = 'Shrinking' ORDER BY priority LIMIT 25;
