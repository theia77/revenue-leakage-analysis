-- Every check returns: name, what was found, what was expected.
-- build.py stops with an error if any pair differs.
SELECT 'raw rows loaded' AS check_name, count(*) AS found, 1067371 AS expected FROM raw_lines
UNION ALL SELECT 'every raw row is in clean_lines once', count(DISTINCT raw_line_id), (SELECT count(*) FROM raw_lines) FROM clean_lines
UNION ALL SELECT 'kept + excluded = raw', (SELECT count(*) FROM fact_order_lines) + count(*) FILTER (exclusion_reason IS NOT NULL), (SELECT count(*) FROM raw_lines) FROM clean_lines
UNION ALL SELECT 'amount kept + excluded = raw amount, in pence',
    CAST(round(100 * ((SELECT sum(amount) FROM fact_order_lines) + sum(amount) FILTER (exclusion_reason IS NOT NULL))) AS BIGINT),
    (SELECT CAST(round(100 * sum(CAST("Quantity" AS DOUBLE) * CAST("Price" AS DOUBLE))) AS BIGINT) FROM raw_lines) FROM clean_lines
UNION ALL SELECT 'sheet overlap: rows in sheet 1 but not sheet 2', count(*), 0 FROM (
    SELECT invoice_no, product_code, description, quantity, invoice_ts, unit_price, customer_id, country FROM clean_lines WHERE sheet_no = 1 AND invoice_ts >= TIMESTAMP '2010-12-01'
    EXCEPT ALL
    SELECT invoice_no, product_code, description, quantity, invoice_ts, unit_price, customer_id, country FROM clean_lines WHERE sheet_no = 2)
UNION ALL SELECT 'invoices still in both sheets', count(*), 0 FROM (SELECT invoice_no FROM clean_lines WHERE exclusion_reason IS NULL GROUP BY 1 HAVING count(DISTINCT sheet_no) > 1)
UNION ALL SELECT 'kept codes that do not look like products', count(DISTINCT product_code), 0 FROM fact_order_lines
    WHERE NOT regexp_matches(product_code, '^([0-9]{5}[A-Z]*|DCGS.*|PADS|SP1002)$')
UNION ALL SELECT 'sales with quantity or price not above zero', count(*), 0 FROM fact_order_lines WHERE line_type = 'sale' AND (quantity <= 0 OR unit_price <= 0)
UNION ALL SELECT 'cancellations with quantity not below zero', count(*), 0 FROM fact_order_lines WHERE line_type = 'cancellation' AND quantity >= 0
UNION ALL SELECT 'quick reversals net to zero, in pence', CAST(round(100 * coalesce(sum(amount), 0)) AS BIGINT), 0 FROM fact_order_lines WHERE is_quick_reversal
UNION ALL SELECT 'lines used in more than one reversal', count(*), 0 FROM (SELECT id FROM (SELECT sale_line_id AS id FROM quick_reversals UNION ALL SELECT cancel_line_id FROM quick_reversals) GROUP BY id HAVING count(*) > 1)
UNION ALL SELECT 'duplicate product keys', count(*) - count(DISTINCT product_code), 0 FROM dim_product
UNION ALL SELECT 'duplicate customer keys', count(*) - count(DISTINCT customer_id), 0 FROM dim_customer
UNION ALL SELECT 'fact rows lost or added when joined to all dimensions', count(*), (SELECT count(*) FROM fact_order_lines)
    FROM fact_order_lines f JOIN dim_product USING (product_code) JOIN dim_customer USING (customer_id) JOIN dim_country USING (country) JOIN dim_date d ON d.date = f.invoice_date;
