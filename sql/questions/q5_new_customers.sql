-- Q5. Do new customers come back, and is that getting better or worse?
-- "New" = no order in the previous 180 days. The same look-back is used for every
-- month, because the data starts in December 2009 and older history is not visible.
-- name: q5_returns
WITH o AS (SELECT customer_id, order_date, lag(order_date) OVER w AS prev, lead(order_date) OVER w AS next
           FROM order_days WINDOW w AS (PARTITION BY customer_id ORDER BY order_date)),
starts AS (
    SELECT *, date_trunc('quarter', order_date + INTERVAL 1 MONTH) - INTERVAL 1 MONTH AS q
    FROM o
    WHERE (prev IS NULL OR order_date - prev > 180)
      AND order_date >= DATE '2010-06-01' AND order_date < DATE '2011-09-01'
)
SELECT CAST(q AS DATE) AS quarter_start, count(*) AS new_customers,
    count(*) FILTER (next - order_date <= 90) AS back_in_90_days,
    round(100.0 * count(*) FILTER (next - order_date <= 90) / count(*), 1) AS back_pct,
    count(*) FILTER (prev IS NOT NULL) AS seen_before_the_180_days
FROM starts GROUP BY 1 ORDER BY 1;
