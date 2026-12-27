-- Star schema: one fact table (one row per invoice line) and four dimensions.

CREATE OR REPLACE TABLE fact_order_lines AS
WITH reversed_lines AS (
    SELECT sale_line_id AS raw_line_id FROM quick_reversals
    UNION ALL
    SELECT cancel_line_id FROM quick_reversals
)
SELECT
    c.raw_line_id                 AS line_id,
    c.invoice_no,
    CAST(c.invoice_ts AS DATE)    AS invoice_date,
    c.invoice_ts,
    coalesce(c.customer_id, 0)    AS customer_id,   -- 0 = no customer recorded
    c.product_code,
    c.country,
    c.line_type,
    c.quantity,
    c.unit_price,
    c.amount,                                       -- negative on cancellations
    r.raw_line_id IS NOT NULL     AS is_quick_reversal
FROM clean_lines c
LEFT JOIN reversed_lines r USING (raw_line_id)
WHERE c.exclusion_reason IS NULL;

-- A product's name is the one used most often on its lines (latest wins a tie).
CREATE OR REPLACE TABLE dim_product AS
WITH names AS (
    SELECT product_code, description,
           row_number() OVER (PARTITION BY product_code
                              ORDER BY count(*) DESC, max(invoice_ts) DESC, description) AS rn
    FROM clean_lines
    WHERE exclusion_reason IS NULL AND description IS NOT NULL
    GROUP BY product_code, description
)
SELECT f.product_code, coalesce(n.description, 'No name recorded') AS product_name
FROM (SELECT DISTINCT product_code FROM fact_order_lines) f
LEFT JOIN names n ON n.product_code = f.product_code AND n.rn = 1;

-- 13 customers appear under two countries; the latest one is used here.
-- fact_order_lines keeps the country of each order.
CREATE OR REPLACE TABLE dim_customer AS
SELECT
    customer_id,
    CASE WHEN customer_id = 0 THEN 'No customer recorded' ELSE CAST(customer_id AS VARCHAR) END AS customer_label,
    CASE WHEN customer_id = 0 THEN 'Not known' ELSE arg_max(country, (invoice_ts, line_id)) END AS latest_country,
    min(invoice_date) FILTER (line_type = 'sale') AS first_order_date,
    max(invoice_date) FILTER (line_type = 'sale') AS last_order_date
FROM fact_order_lines
GROUP BY customer_id;

CREATE OR REPLACE TABLE dim_country AS
SELECT DISTINCT country, country = 'United Kingdom' AS is_home_market
FROM fact_order_lines;

CREATE OR REPLACE TABLE dim_date AS
SELECT
    CAST(d AS DATE)                  AS date,
    CAST(date_trunc('month', d) AS DATE) AS month_start,
    strftime(d, '%b %Y')             AS month_label,
    -- Business years run December to November
    CASE WHEN d < DATE '2010-12-01' THEN 'Year 1'
         WHEN d < DATE '2011-12-01' THEN 'Year 2'
         ELSE 'After Year 2' END     AS business_year,
    (month(d) % 12) + 1              AS business_month_no,  -- December = 1
    strftime(d, '%b')                AS month_name
FROM range(DATE '2009-12-01', DATE '2012-01-01', INTERVAL 1 DAY) AS r(d);
