-- Q4. Is there a warning sign before customers stop buying?
-- Customers with 3+ order days in the 12 months before a snapshot. Two snapshots,
-- so a sign that works once by luck shows up. "Stopped" = no order in the next 6 months.
-- name: q4_signs
WITH s AS (
    SELECT DATE '2010-12-01' AS snap, * FROM customer_snapshot(DATE '2010-12-01')
    UNION ALL
    SELECT DATE '2011-06-01', * FROM customer_snapshot(DATE '2011-06-01')
),
x AS (
    SELECT s.*, days_quiet / greatest(usual_gap, 1) AS quiet_ratio,
        NOT EXISTS (SELECT 1 FROM order_days o WHERE o.customer_id = s.customer_id
                    AND o.order_date >= snap AND o.order_date < snap + INTERVAL 6 MONTH) AS stopped
    FROM s WHERE orders_12m >= 3
),
signs AS (
    SELECT snap, stopped, '1. Quiet time against own usual gap' AS sign,
        CASE WHEN quiet_ratio <= 1 THEN 'a. up to 1x' WHEN quiet_ratio <= 2 THEN 'b. 1x to 2x' WHEN quiet_ratio <= 3 THEN 'c. 2x to 3x' ELSE 'd. over 3x' END AS level FROM x
    UNION ALL
    SELECT snap, stopped, '2. Days since last order',
        CASE WHEN days_quiet <= 30 THEN 'a. up to 30' WHEN days_quiet <= 60 THEN 'b. 31 to 60' WHEN days_quiet <= 90 THEN 'c. 61 to 90' ELSE 'd. over 90' END FROM x
    UNION ALL
    SELECT snap, stopped, '3. Sales in last 6 months against the 6 before',
        CASE WHEN sales_prior_6m = 0 THEN 'e. no earlier sales' WHEN sales_last_6m >= sales_prior_6m THEN 'a. same or higher'
             WHEN sales_last_6m >= 0.5 * sales_prior_6m THEN 'b. down to half' WHEN sales_last_6m > 0 THEN 'c. down more than half' ELSE 'd. nothing' END FROM x
)
SELECT snap, sign, level, count(*) AS customers, count(*) FILTER (stopped) AS stopped,
    round(100.0 * count(*) FILTER (stopped) / count(*), 1) AS stopped_pct
FROM signs GROUP BY ALL ORDER BY sign, snap, level;
