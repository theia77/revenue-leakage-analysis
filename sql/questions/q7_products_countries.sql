-- Q7. Which products and countries lost the most revenue, and who explains it?
-- name: q7_countries
WITH c AS (
    SELECT country, customer_id,
        coalesce(sum(amount) FILTER (business_year = 'Year 1'), 0) AS y1, coalesce(sum(amount) FILTER (business_year = 'Year 2'), 0) AS y2
    FROM fact_order_lines JOIN dim_date ON date = invoice_date WHERE business_year <> 'After Year 2' GROUP BY ALL
)
SELECT country, count(*) FILTER (customer_id > 0) AS customers, round(sum(y1), 0) AS year_1, round(sum(y2), 0) AS year_2, round(sum(y2 - y1), 0) AS change,
    round(100 * (sum(y2) / nullif(sum(y1), 0) - 1), 1) AS change_pct,
    arg_min(customer_id, y2 - y1) AS biggest_faller, round(min(y2 - y1), 0) AS biggest_fall
FROM c GROUP BY 1 HAVING greatest(sum(y1), sum(y2)) >= 20000 ORDER BY change;

-- "stopped" = no sale in the last 6 months of Year 2, which suggests the product was dropped
-- name: q7_products
WITH c AS (
    SELECT product_code, customer_id,
        coalesce(sum(amount) FILTER (business_year = 'Year 1'), 0) AS y1, coalesce(sum(amount) FILTER (business_year = 'Year 2'), 0) AS y2,
        max(invoice_date) FILTER (line_type = 'sale') AS last_sale
    FROM fact_order_lines JOIN dim_date ON date = invoice_date WHERE business_year <> 'After Year 2' GROUP BY ALL
)
SELECT product_code, any_value(product_name) AS product, round(sum(y1), 0) AS year_1, round(sum(y2), 0) AS year_2, round(sum(y2 - y1), 0) AS change,
    max(last_sale) < DATE '2011-06-01' AS stopped,
    arg_min(customer_id, y2 - y1) AS biggest_faller, round(min(y2 - y1), 0) AS biggest_fall
FROM c JOIN dim_product USING (product_code) GROUP BY 1 ORDER BY change LIMIT 20;

-- name: q7_product_groups
WITH p AS (
    SELECT product_code, coalesce(sum(amount) FILTER (business_year = 'Year 1'), 0) AS y1, coalesce(sum(amount) FILTER (business_year = 'Year 2'), 0) AS y2,
        min(invoice_date) FILTER (line_type = 'sale') AS first_sale, max(invoice_date) FILTER (line_type = 'sale') AS last_sale
    FROM fact_order_lines JOIN dim_date ON date = invoice_date WHERE business_year <> 'After Year 2' GROUP BY 1
)
SELECT CASE WHEN first_sale >= DATE '2010-12-01' THEN 'First sold in Year 2'
            WHEN last_sale < DATE '2011-06-01' THEN 'No sale in the last 6 months of Year 2'
            WHEN y2 < y1 THEN 'Still sold, down' ELSE 'Still sold, up' END AS product_group,
    count(*) AS products, round(sum(y1), 0) AS year_1, round(sum(y2), 0) AS year_2, round(sum(y2 - y1), 0) AS change
FROM p GROUP BY 1 ORDER BY change;
