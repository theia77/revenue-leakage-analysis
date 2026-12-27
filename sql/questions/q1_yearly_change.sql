-- Q1. How did revenue, orders and average order value change?
-- name: q1_years
SELECT business_year,
    round(sum(amount), 0) AS net_revenue,
    round(sum(amount) FILTER (line_type = 'sale'), 0) AS sales,
    count(DISTINCT invoice_no) FILTER (line_type = 'sale' AND NOT is_quick_reversal) AS orders,
    round(sum(amount) FILTER (line_type = 'sale' AND NOT is_quick_reversal)
        / count(DISTINCT invoice_no) FILTER (line_type = 'sale' AND NOT is_quick_reversal), 2) AS avg_order_value,
    count(DISTINCT customer_id) FILTER (customer_id > 0 AND line_type = 'sale' AND NOT is_quick_reversal) AS ordering_customers
FROM fact_order_lines JOIN dim_date ON date = invoice_date
WHERE business_year <> 'After Year 2'
GROUP BY business_year ORDER BY business_year;

-- name: q1_months
WITH m AS (
    SELECT business_month_no, month_name,
        sum(amount) FILTER (business_year = 'Year 1') AS y1,
        sum(amount) FILTER (business_year = 'Year 2') AS y2
    FROM fact_order_lines JOIN dim_date ON date = invoice_date
    WHERE business_year <> 'After Year 2'
    GROUP BY ALL
)
SELECT business_month_no, month_name, round(y1, 0) AS year_1, round(y2, 0) AS year_2,
    round(y2 - y1, 0) AS change, round(100 * (y2 / y1 - 1), 1) AS change_pct,
    round(sum(y2 - y1) OVER (ORDER BY business_month_no), 0) AS running_change
FROM m ORDER BY business_month_no;
