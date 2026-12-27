-- Q2. Which customer groups explain the change in net revenue?
-- name: q2_bridge
WITH g AS (
    SELECT customer_group, count(*) AS customers, sum(y1_net) AS y1, sum(y2_net) AS y2
    FROM customer_groups GROUP BY 1
    UNION ALL
    SELECT 'No customer recorded', NULL,
        sum(amount) FILTER (business_year = 'Year 1'), sum(amount) FILTER (business_year = 'Year 2')
    FROM fact_order_lines JOIN dim_date ON date = invoice_date WHERE customer_id = 0
)
SELECT customer_group, customers, round(y1, 0) AS year_1, round(y2, 0) AS year_2, round(y2 - y1, 0) AS change
FROM g
ORDER BY array_position(['Lost', 'Shrinking', 'Growing', 'New', 'No customer recorded', 'Did not buy'], customer_group);

-- Leakage without double counting. Cancellations by lost and shrinking customers
-- are already inside their fall in net revenue, so only the others are added.
-- name: q2_leakage
WITH c AS (
    SELECT coalesce(customer_group, 'No customer recorded') AS grp, -sum(amount) AS cancelled
    FROM fact_order_lines f JOIN dim_date ON date = invoice_date
    LEFT JOIN customer_groups g USING (customer_id)
    WHERE line_type = 'cancellation' AND NOT is_quick_reversal AND business_year = 'Year 2'
    GROUP BY 1
)
SELECT 1 AS sort, 'Lost customers: their Year 1 revenue' AS part, round(sum(y1_net - y2_net), 0) AS pounds FROM customer_groups WHERE customer_group = 'Lost'
UNION ALL SELECT 2, 'Shrinking customers: fall in revenue', round(sum(y1_net - y2_net), 0) FROM customer_groups WHERE customer_group = 'Shrinking'
UNION ALL SELECT 3, 'Year 2 cancellations by everyone else', round(sum(cancelled), 0) FROM c WHERE grp NOT IN ('Lost', 'Shrinking')
UNION ALL SELECT 4, 'For information: cancellations already inside the first two', round(sum(cancelled), 0) FROM c WHERE grp IN ('Lost', 'Shrinking')
ORDER BY sort;
