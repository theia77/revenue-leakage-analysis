-- Q3. Who are the lost customers: big or small, regular or one-time?
-- name: q3_by_orders
WITH b AS (
    SELECT g.*, o.n AS orders,
        CASE WHEN o.n = 1 THEN '1 order' WHEN o.n = 2 THEN '2 orders' WHEN o.n <= 5 THEN '3 to 5 orders' ELSE '6 or more orders' END AS band
    FROM customer_groups g
    JOIN (SELECT customer_id, count(*) AS n FROM order_days WHERE order_date < DATE '2010-12-01' GROUP BY 1) o USING (customer_id)
    WHERE y1_net > 0
)
SELECT band, count(*) AS customers, count(*) FILTER (customer_group = 'Lost') AS lost,
    round(100.0 * count(*) FILTER (customer_group = 'Lost') / count(*), 1) AS lost_pct,
    round(sum(y1_net), 0) AS y1_revenue,
    round(sum(y1_net) FILTER (customer_group = 'Lost'), 0) AS y1_revenue_of_lost,
    round(100 * sum(y1_net) FILTER (customer_group = 'Lost') / sum(y1_net), 1) AS revenue_lost_pct
FROM b GROUP BY band ORDER BY min(orders);

-- name: q3_by_size
WITH b AS (SELECT *, ntile(10) OVER (ORDER BY y1_net DESC, customer_id) AS decile FROM customer_groups WHERE y1_net > 0)
SELECT CASE WHEN decile = 1 THEN 'Top 10% by spend' WHEN decile <= 5 THEN 'Next 40%' ELSE 'Bottom half' END AS size_band,
    count(*) AS customers, count(*) FILTER (customer_group = 'Lost') AS lost,
    round(100.0 * count(*) FILTER (customer_group = 'Lost') / count(*), 1) AS lost_pct,
    round(sum(y1_net) FILTER (customer_group = 'Lost'), 0) AS y1_revenue_of_lost,
    count(*) FILTER (customer_group = 'Shrinking') AS shrinking,
    round(sum(y1_net - y2_net) FILTER (customer_group = 'Shrinking'), 0) AS fall_of_shrinking
FROM b GROUP BY 1 ORDER BY min(decile);

-- How concentrated the losses are, and how many "lost" customers came back in the
-- nine days after Year 2.
-- name: q3_concentration
WITH l AS (
    SELECT customer_group, y1_net - y2_net AS fall,
        row_number() OVER (PARTITION BY customer_group ORDER BY y1_net - y2_net DESC) AS rn,
        customer_id IN (SELECT customer_id FROM order_days WHERE order_date >= DATE '2011-12-01') AS back_in_december
    FROM customer_groups WHERE customer_group IN ('Lost', 'Shrinking')
)
SELECT customer_group, count(*) AS customers, round(sum(fall), 0) AS total_fall,
    round(100 * sum(fall) FILTER (rn <= 10) / sum(fall), 1) AS top_10_pct,
    round(100 * sum(fall) FILTER (rn <= 100) / sum(fall), 1) AS top_100_pct,
    count(*) FILTER (back_in_december) AS ordered_1_to_9_dec_2011
FROM l GROUP BY 1 ORDER BY 1;

-- Some "shrinking" customers had in fact stopped: they ordered early in Year 2 and
-- then not again. Split by whether they ordered in the last 6 months of Year 2.
-- name: q3_shrinking_split
WITH s AS (
    SELECT g.*, EXISTS (SELECT 1 FROM order_days o WHERE o.customer_id = g.customer_id
                        AND o.order_date >= DATE '2011-06-01' AND o.order_date < DATE '2011-12-01') AS active
    FROM customer_groups g WHERE customer_group = 'Shrinking'
)
SELECT CASE WHEN active THEN 'Still ordering' ELSE 'No order in the last 6 months of Year 2' END AS status,
    count(*) AS customers, round(sum(y1_net), 0) AS year_1, round(sum(y2_net), 0) AS year_2, round(sum(y1_net - y2_net), 0) AS fall
FROM s GROUP BY 1 ORDER BY 1;
