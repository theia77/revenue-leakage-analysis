-- Shared building blocks for the business questions.

-- One row per customer per day with an order. Orders undone within 24 hours do
-- not count as orders.
CREATE OR REPLACE VIEW order_days AS
SELECT customer_id, invoice_date AS order_date, sum(amount) AS sales
FROM fact_order_lines
WHERE customer_id > 0 AND line_type = 'sale' AND NOT is_quick_reversal
GROUP BY customer_id, invoice_date;

-- One row per identified customer: net revenue by year and the resulting group.
CREATE OR REPLACE VIEW customer_groups AS
WITH y AS (
    SELECT f.customer_id,
        coalesce(sum(amount) FILTER (business_year = 'Year 1'), 0) AS y1_net,
        coalesce(sum(amount) FILTER (business_year = 'Year 2'), 0) AS y2_net
    FROM fact_order_lines f JOIN dim_date d ON d.date = f.invoice_date
    WHERE customer_id > 0
    GROUP BY f.customer_id
)
SELECT *,
    CASE WHEN y1_net > 0 AND y2_net <= 0      THEN 'Lost'
         WHEN y1_net > 0 AND y2_net < y1_net  THEN 'Shrinking'
         WHEN y1_net > 0                      THEN 'Growing'
         WHEN y2_net > 0                      THEN 'New'
         ELSE 'Did not buy' END               AS customer_group
FROM y;

-- What was known about each customer on a given day, from the 12 months before it.
-- Nothing on or after the snapshot day is used.
CREATE OR REPLACE MACRO customer_snapshot(snapshot_day) AS TABLE
SELECT
    o.customer_id,
    count(*)                                        AS orders_12m,
    max(order_date)                                 AS last_order,
    snapshot_day - max(order_date)                  AS days_quiet,
    (max(order_date) - min(order_date)) / nullif(count(*) - 1, 0) AS usual_gap,
    coalesce(sum(sales) FILTER (order_date >= snapshot_day - INTERVAL 6 MONTH), 0) AS sales_last_6m,
    coalesce(sum(sales) FILTER (order_date <  snapshot_day - INTERVAL 6 MONTH), 0) AS sales_prior_6m,
    any_value(n.net)                                AS net_12m
FROM order_days o
JOIN (SELECT customer_id, sum(amount) AS net FROM fact_order_lines
      WHERE invoice_date >= snapshot_day - INTERVAL 12 MONTH AND invoice_date < snapshot_day
      GROUP BY customer_id) n USING (customer_id)
WHERE order_date >= snapshot_day - INTERVAL 12 MONTH AND order_date < snapshot_day
GROUP BY o.customer_id
HAVING any_value(n.net) > 0;
