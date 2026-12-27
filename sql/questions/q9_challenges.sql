-- Q9. Do the conclusions survive hard questions?

-- How much did Year 1's customers spend in Year 2? (net revenue retention)
-- name: q9_retention
SELECT count(*) AS year_1_customers, round(sum(y1_net), 0) AS year_1, round(sum(y2_net), 0) AS year_2,
    round(100 * sum(y2_net) / sum(y1_net), 1) AS revenue_retained_pct
FROM customer_groups WHERE y1_net > 0;

-- "Shrinking" includes customers who stopped part-way through Year 2. Regroup the
-- loss by whether the customer still ordered in the last 6 months of Year 2.
-- name: q9_stopped_or_active
SELECT CASE WHEN customer_group = 'Lost' THEN '1. Lost: did not buy in Year 2'
            WHEN active THEN '3. Still ordering, spending less' ELSE '2. Stopped during Year 2' END AS status,
    count(*) AS customers, round(sum(y1_net - y2_net), 0) AS fall
FROM (SELECT g.*, EXISTS (SELECT 1 FROM order_days o WHERE o.customer_id = g.customer_id
                          AND o.order_date >= DATE '2011-06-01' AND o.order_date < DATE '2011-12-01') AS active
      FROM customer_groups g WHERE customer_group IN ('Lost', 'Shrinking'))
GROUP BY 1 ORDER BY 1;

-- Is the loss out of proportion to the customers' size?
-- name: q9_size_share
WITH s AS (SELECT *, ntile(10) OVER (ORDER BY y1_net DESC, customer_id) AS decile FROM customer_groups WHERE y1_net > 0),
b AS (SELECT CASE WHEN decile = 1 THEN '1. Top 10%' WHEN decile <= 5 THEN '2. Next 40%' ELSE '3. Bottom half' END AS size_band,
             sum(y1_net) AS y1, sum(greatest(y1_net - y2_net, 0)) AS fall, sum(y2_net) AS y2 FROM s GROUP BY 1)
SELECT size_band, round(100 * y1 / sum(y1) OVER (), 1) AS share_of_year_1_revenue_pct, round(100 * fall / sum(fall) OVER (), 1) AS share_of_falls_pct,
    round(100 * (y2 / y1 - 1), 1) AS net_change_pct
FROM b ORDER BY 1;

-- Do big fallers recover on their own? Take the 25 largest falls between the first
-- halves (Dec-May) of the two years, then compare the second halves (Jun-Nov).
-- name: q9_rebound
WITH h AS (
    SELECT customer_id,
        coalesce(sum(amount) FILTER (invoice_date < DATE '2010-06-01'), 0) AS first_y1,
        coalesce(sum(amount) FILTER (invoice_date >= DATE '2010-06-01' AND invoice_date < DATE '2010-12-01'), 0) AS second_y1,
        coalesce(sum(amount) FILTER (invoice_date >= DATE '2010-12-01' AND invoice_date < DATE '2011-06-01'), 0) AS first_y2,
        coalesce(sum(amount) FILTER (invoice_date >= DATE '2011-06-01' AND invoice_date < DATE '2011-12-01'), 0) AS second_y2
    FROM fact_order_lines WHERE customer_id > 0 GROUP BY 1
),
r AS (SELECT *, row_number() OVER (ORDER BY first_y1 - first_y2 DESC, customer_id) AS rn FROM h WHERE first_y2 > 0 AND first_y2 < first_y1),
g AS (SELECT '25 largest falls' AS grp, * EXCLUDE (rn) FROM r WHERE rn <= 25
      UNION ALL SELECT 'Everyone who bought in both first halves', * FROM h WHERE first_y1 > 0 AND first_y2 > 0)
SELECT grp, count(*) AS customers, round(100 * (sum(first_y2) / sum(first_y1) - 1), 1) AS first_half_change_pct,
    round(100 * (sum(second_y2) / sum(second_y1) - 1), 1) AS second_half_change_pct, count(*) FILTER (second_y2 < second_y1) AS still_down
FROM g GROUP BY 1 ORDER BY 1;

-- Price or volume? Average price paid for products sold in both years, weighted by Year 1 units.
-- name: q9_price_volume
WITH p AS (
    SELECT grp, product_code,
        sum(quantity) FILTER (business_year = 'Year 1') AS u1, sum(quantity) FILTER (business_year = 'Year 2') AS u2,
        sum(amount) FILTER (business_year = 'Year 1') AS r1, sum(amount) FILTER (business_year = 'Year 2') AS r2
    FROM fact_order_lines JOIN dim_date ON date = invoice_date,
         (VALUES ('All sales'), ('Known customers only')) AS v(grp)
    WHERE line_type = 'sale' AND NOT is_quick_reversal AND business_year <> 'After Year 2' AND (grp = 'All sales' OR customer_id > 0)
    GROUP BY ALL
)
SELECT grp, sum(u1) AS units_year_1, sum(u2) AS units_year_2, round(100.0 * (sum(u2) / sum(u1) - 1), 1) AS units_change_pct,
    round(100 * (sum(r2 / u2 * u1) FILTER (u1 > 0 AND u2 > 0) / sum(r1) FILTER (u1 > 0 AND u2 > 0) - 1), 1) AS price_change_same_products_pct
FROM p GROUP BY grp ORDER BY grp;

-- Who are the sales with no customer recorded? Invoices that also carry website
-- postage (code DOT), and the price paid against known customers for the same product.
-- name: q9_no_customer
WITH web AS (SELECT DISTINCT invoice_no FROM clean_lines WHERE product_code = 'DOT'),
price AS (SELECT median(a / b) AS ratio FROM (
    SELECT median(unit_price) FILTER (customer_id = 0) AS a, median(unit_price) FILTER (customer_id > 0) AS b
    FROM fact_order_lines WHERE line_type = 'sale' GROUP BY product_code HAVING count(*) FILTER (customer_id = 0) >= 20) WHERE b > 0)
SELECT business_year, round(sum(amount), 0) AS sales, round(100 * sum(amount) FILTER (invoice_no IN (SELECT invoice_no FROM web)) / sum(amount), 1) AS website_postage_pct,
    round(any_value(ratio), 2) AS typical_price_ratio
FROM fact_order_lines JOIN dim_date ON date = invoice_date, price
WHERE customer_id = 0 AND line_type = 'sale' AND business_year <> 'After Year 2' GROUP BY 1 ORDER BY 1;

-- Do the main results depend on a cleaning choice or a few customers?
-- name: q9_sensitivity
WITH base AS (SELECT f.*, business_year FROM fact_order_lines f JOIN dim_date ON date = invoice_date WHERE business_year <> 'After Year 2'),
first_copy AS (SELECT min(line_id) AS line_id FROM fact_order_lines GROUP BY invoice_no, product_code, quantity, unit_price, invoice_ts, customer_id),
biggest AS (SELECT customer_id FROM customer_groups ORDER BY greatest(y1_net, y2_net) DESC, customer_id LIMIT 25),
v AS (
    SELECT 1 AS sort, 'As published' AS version, * FROM base
    UNION ALL SELECT 2, 'Identical lines removed', * FROM base WHERE line_id IN (SELECT line_id FROM first_copy)
    UNION ALL SELECT 3, 'UK only', * FROM base WHERE country = 'United Kingdom'
    UNION ALL SELECT 4, 'Without the 25 biggest customers', * FROM base WHERE customer_id NOT IN (SELECT customer_id FROM biggest)
),
t AS (SELECT sort, version, sum(amount) FILTER (business_year = 'Year 2') / sum(amount) FILTER (business_year = 'Year 1') - 1 AS growth FROM v GROUP BY ALL),
c AS (SELECT version, customer_id, coalesce(sum(amount) FILTER (business_year = 'Year 1'), 0) AS y1, coalesce(sum(amount) FILTER (business_year = 'Year 2'), 0) AS y2
      FROM v WHERE customer_id > 0 GROUP BY ALL)
SELECT version, round(100 * any_value(growth), 1) AS revenue_growth_pct,
    round(100.0 * count(*) FILTER (y1 > 0 AND y2 <= 0) / count(*) FILTER (y1 > 0), 1) AS customers_lost_pct,
    round(100 * sum(y2) FILTER (y1 > 0) / sum(y1) FILTER (y1 > 0), 1) AS revenue_retained_pct
FROM t JOIN c USING (version) GROUP BY sort, version ORDER BY sort;
