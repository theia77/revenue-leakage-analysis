-- Exact totals that the Excel workbook is compared with.
-- name: q0_totals
WITH y AS (
    SELECT business_year, line_type, amount, invoice_no
    FROM fact_order_lines JOIN dim_date ON date = invoice_date WHERE business_year <> 'After Year 2'
),
t AS (
    SELECT 1 AS sort, 'Rows in the raw file' AS item, CAST(count(*) AS DOUBLE) AS value FROM raw_lines
    UNION ALL SELECT 2, 'Rows kept', count(*) FROM fact_order_lines
    UNION ALL SELECT 3, 'Net revenue, all dates', sum(amount) FROM fact_order_lines
    UNION ALL SELECT 10 + (row_number() OVER (ORDER BY exclusion_reason)), 'Rows left out: ' || exclusion_reason, count(*) FROM clean_lines WHERE exclusion_reason IS NOT NULL GROUP BY exclusion_reason
    UNION ALL SELECT 30 + CAST(right(business_year, 1) AS INTEGER), business_year || ' sales', sum(amount) FROM y WHERE line_type = 'sale' GROUP BY business_year
    UNION ALL SELECT 32 + CAST(right(business_year, 1) AS INTEGER), business_year || ' cancellations', sum(amount) FROM y WHERE line_type = 'cancellation' GROUP BY business_year
    UNION ALL SELECT 34 + CAST(right(business_year, 1) AS INTEGER), business_year || ' net revenue', sum(amount) FROM y GROUP BY business_year
    UNION ALL SELECT 36 + CAST(right(business_year, 1) AS INTEGER), business_year || ' invoices with a sale', count(DISTINCT invoice_no) FROM y WHERE line_type = 'sale' GROUP BY business_year
    UNION ALL SELECT 40 + array_position(['Lost', 'Shrinking', 'Growing', 'New'], customer_group), customer_group || ' customers', count(*) FROM customer_groups WHERE customer_group <> 'Did not buy' GROUP BY customer_group
    UNION ALL SELECT 50 + array_position(['Lost', 'Shrinking', 'Growing', 'New'], customer_group), customer_group || ' customers: change in revenue', sum(y2_net - y1_net) FROM customer_groups WHERE customer_group <> 'Did not buy' GROUP BY customer_group
    UNION ALL SELECT 60, '25 largest falls among shrinking customers', sum(f) FROM (SELECT y1_net - y2_net AS f FROM customer_groups WHERE customer_group = 'Shrinking' ORDER BY f DESC LIMIT 25)
)
SELECT sort, item, round(value, 2) AS value FROM t ORDER BY sort;
