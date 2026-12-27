-- Q6. Where do cancellations concentrate? Quick reversals are left out.
-- name: q6_concentration
WITH c AS (
    SELECT business_year, customer_id, product_code, invoice_no, -amount AS v
    FROM fact_order_lines JOIN dim_date ON date = invoice_date
    WHERE line_type = 'cancellation' AND NOT is_quick_reversal AND business_year <> 'After Year 2'
),
r AS (
    SELECT business_year, 'customers' AS by_what, v FROM (SELECT business_year, customer_id, sum(v) v FROM c GROUP BY ALL)
    UNION ALL SELECT business_year, 'products', v FROM (SELECT business_year, product_code, sum(v) v FROM c GROUP BY ALL)
    UNION ALL SELECT business_year, 'cancellation invoices', v FROM (SELECT business_year, invoice_no, sum(v) v FROM c GROUP BY ALL)
),
k AS (SELECT *, row_number() OVER (PARTITION BY business_year, by_what ORDER BY v DESC) rn FROM r)
SELECT by_what, business_year, count(*) AS how_many, round(sum(v), 0) AS cancelled,
    round(100 * sum(v) FILTER (rn <= 10) / sum(v), 1) AS top_10_pct
FROM k GROUP BY 1, 2 ORDER BY 1, 2;

-- name: q6_countries
SELECT country, count(DISTINCT customer_id) AS customers,
    round(sum(amount) FILTER (line_type = 'sale'), 0) AS sales,
    round(-coalesce(sum(amount) FILTER (line_type = 'cancellation'), 0), 0) AS cancelled,
    round(-100 * coalesce(sum(amount) FILTER (line_type = 'cancellation'), 0) / sum(amount) FILTER (line_type = 'sale'), 2) AS rate_pct
FROM fact_order_lines JOIN dim_date ON date = invoice_date
WHERE NOT is_quick_reversal AND business_year <> 'After Year 2'
GROUP BY 1 HAVING sum(amount) FILTER (line_type = 'sale') >= 50000 ORDER BY rate_pct DESC;

-- name: q6_customers
SELECT customer_id, any_value(latest_country) AS country,
    count(DISTINCT invoice_no) FILTER (line_type = 'cancellation') AS cancellation_invoices,
    round(sum(amount) FILTER (line_type = 'sale'), 0) AS sales,
    round(-sum(amount) FILTER (line_type = 'cancellation'), 0) AS cancelled,
    round(-100 * sum(amount) FILTER (line_type = 'cancellation') / sum(amount) FILTER (line_type = 'sale'), 1) AS rate_pct
FROM fact_order_lines JOIN dim_date ON date = invoice_date JOIN dim_customer USING (customer_id)
WHERE NOT is_quick_reversal AND business_year <> 'After Year 2' AND customer_id > 0
GROUP BY 1 HAVING count(*) FILTER (line_type = 'cancellation') > 0 ORDER BY cancelled DESC LIMIT 15;

-- name: q6_products
SELECT product_code, any_value(product_name) AS product,
    count(DISTINCT customer_id) FILTER (line_type = 'cancellation') AS customers_cancelling,
    round(sum(amount) FILTER (line_type = 'sale'), 0) AS sales,
    round(-sum(amount) FILTER (line_type = 'cancellation'), 0) AS cancelled,
    round(-100 * sum(amount) FILTER (line_type = 'cancellation') / sum(amount) FILTER (line_type = 'sale'), 1) AS rate_pct
FROM fact_order_lines JOIN dim_date ON date = invoice_date JOIN dim_product USING (product_code)
WHERE NOT is_quick_reversal AND business_year <> 'After Year 2'
GROUP BY 1 HAVING count(*) FILTER (line_type = 'cancellation') > 0 ORDER BY cancelled DESC LIMIT 15;

-- Cancellations that were invoiced again: the same customer bought the same product
-- in the 24 hours after cancelling it.
-- name: q6_reinvoiced
WITH c AS (
    SELECT f.*, business_year, EXISTS (SELECT 1 FROM fact_order_lines s WHERE s.line_type = 'sale' AND s.customer_id = f.customer_id
            AND s.product_code = f.product_code AND s.invoice_ts > f.invoice_ts AND s.invoice_ts <= f.invoice_ts + INTERVAL 24 HOUR) AS again
    FROM fact_order_lines f JOIN dim_date ON date = invoice_date
    WHERE line_type = 'cancellation' AND NOT is_quick_reversal AND customer_id > 0 AND business_year <> 'After Year 2'
)
SELECT business_year, round(-sum(amount), 0) AS cancelled, round(-sum(amount) FILTER (again), 0) AS invoiced_again,
    round(100 * sum(amount) FILTER (again) / sum(amount), 1) AS invoiced_again_pct
FROM c GROUP BY 1 ORDER BY 1;
