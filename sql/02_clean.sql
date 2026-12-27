-- Type and tidy every raw row, then give each one either a line type (sale or
-- cancellation) or one reason for being left out. No row is dropped silently.
-- The reasoning behind each rule is in docs/03_data_audit.md.

-- Codes that are not products. The last four look like product codes but are not.
CREATE OR REPLACE TABLE non_product_codes (code VARCHAR PRIMARY KEY, reason VARCHAR);
INSERT INTO non_product_codes VALUES
    ('POST', 'postage and carriage'), ('DOT', 'postage and carriage'),
    ('C2', 'postage and carriage'),   ('C3', 'postage and carriage'),
    ('M', 'manual entry'),            ('D', 'discount'),
    ('S', 'samples'),                 ('B', 'bad debt adjustment'),
    ('ADJUST', 'account adjustment'), ('ADJUST2', 'account adjustment'),
    ('BANK CHARGES', 'fees, commission and services'),
    ('AMAZONFEE', 'fees, commission and services'),
    ('CRUK', 'fees, commission and services'),
    ('TEST001', 'test product'),      ('TEST002', 'test product'),
    ('23444', 'postage and carriage'), ('22016', 'gift voucher'),
    ('23574', 'postage and carriage'), ('23702', 'fees, commission and services');

CREATE OR REPLACE TABLE clean_lines AS
WITH typed AS (
    SELECT
        raw_line_id,
        sheet_no,
        trim("Invoice")                                    AS invoice_no,
        upper(trim("StockCode"))                           AS product_code,
        nullif(trim("Description"), '')                    AS description,
        CAST("Quantity" AS INTEGER)                        AS quantity,
        -- Excel stores dates as days since 1899-12-30; the file is to the minute
        TIMESTAMP '1899-12-30'
            + to_minutes(CAST(round(CAST("InvoiceDate" AS DOUBLE) * 1440) AS BIGINT)) AS invoice_ts,
        CAST(round(CAST("Price" AS DOUBLE), 4) AS DECIMAL(12, 4)) AS unit_price,
        CAST("Customer ID" AS INTEGER)                     AS customer_id,
        CASE trim("Country")
            WHEN 'EIRE' THEN 'Ireland'
            WHEN 'RSA'  THEN 'South Africa'
            WHEN 'USA'  THEN 'United States'
            WHEN 'Korea' THEN 'South Korea'
            ELSE trim("Country")
        END                                                AS country
    FROM raw_lines
)
SELECT
    t.*,
    CAST(quantity * unit_price AS DECIMAL(14, 4)) AS amount,
    CASE
        -- 1 to 9 December 2010 is in both sheets, row for row. Keep sheet 2's copy.
        WHEN sheet_no = 1 AND invoice_ts >= TIMESTAMP '2010-12-01' THEN 'repeated in both sheets'
        WHEN n.code IS NOT NULL                                    THEN n.reason
        WHEN product_code LIKE 'GIFT%'                             THEN 'gift voucher'
        WHEN unit_price = 0                                        THEN 'zero price (stock notes and free items)'
        -- 60 baskets at 649.50 each, reversed 3 minutes later as a manual entry (C556445)
        WHEN invoice_no = '556444'                                 THEN 'known typing error'
    END AS exclusion_reason,
    CASE WHEN invoice_no LIKE 'C%' THEN 'cancellation' ELSE 'sale' END AS line_type
FROM typed t
LEFT JOIN non_product_codes n ON n.code = t.product_code;

-- Quick reversals: a cancellation that undoes the same customer, product, price
-- and quantity within 24 hours. These look like order corrections, not lost
-- business. Each sale is paired with at most one cancellation.
CREATE OR REPLACE TABLE quick_reversals AS
WITH numbered AS (
    SELECT *, row_number() OVER (
                  PARTITION BY line_type, customer_id, product_code, unit_price, abs(quantity), CAST(invoice_ts AS DATE)
                  ORDER BY invoice_ts, raw_line_id) AS n
    FROM clean_lines
    WHERE exclusion_reason IS NULL AND customer_id IS NOT NULL
),
candidates AS (
    SELECT s.raw_line_id AS sale_line_id, c.raw_line_id AS cancel_line_id,
           row_number() OVER (PARTITION BY c.raw_line_id ORDER BY s.invoice_ts DESC, s.raw_line_id) AS rank_for_cancel,
           row_number() OVER (PARTITION BY s.raw_line_id ORDER BY c.invoice_ts, c.raw_line_id)      AS rank_for_sale
    FROM numbered c
    JOIN numbered s
      ON  s.line_type = 'sale' AND c.line_type = 'cancellation'
      AND s.customer_id = c.customer_id
      AND s.product_code = c.product_code
      AND s.unit_price = c.unit_price
      AND s.quantity = -c.quantity
      AND s.n = c.n
      AND s.invoice_ts <= c.invoice_ts
      AND s.invoice_ts >= c.invoice_ts - INTERVAL 24 HOUR
)
SELECT sale_line_id, cancel_line_id
FROM candidates
WHERE rank_for_cancel = 1 AND rank_for_sale = 1;
