-- Slim tables for the Power BI report: a star schema with readable column names.
-- Customer 0 stands for lines with no customer recorded.

CREATE OR REPLACE VIEW report_sales AS
SELECT invoice_no AS "Invoice", invoice_date AS "Date", customer_id AS "Customer ID", product_code AS "Product code",
    country AS "Country", line_type AS "Line type", is_quick_reversal AS "Quick reversal", CAST(amount AS DOUBLE) AS "Amount"
FROM fact_order_lines;

CREATE OR REPLACE VIEW report_customers AS
WITH sized AS (
    SELECT customer_id, ntile(10) OVER (ORDER BY y1_net DESC, customer_id) AS decile FROM customer_groups WHERE y1_net > 0
),
ordered AS (SELECT customer_id, count(*) AS n FROM order_days WHERE order_date < DATE '2010-12-01' GROUP BY 1)
SELECT c.customer_id AS "Customer ID", c.customer_label AS "Customer", c.latest_country AS "Customer country", c.last_order_date AS "Last order",
    CASE WHEN c.customer_id = 0 THEN 'No customer recorded' WHEN g.customer_group = 'Did not buy' THEN 'No net purchase' ELSE g.customer_group END AS "Customer group",
    CASE WHEN c.customer_id = 0 THEN 5 ELSE array_position(['Lost', 'Shrinking', 'Growing', 'New', '-', 'Did not buy'], g.customer_group) END AS "Group order",
    CASE WHEN s.decile IS NULL THEN 'Did not buy in Year 1' WHEN s.decile = 1 THEN 'Top 10% by spend' WHEN s.decile <= 5 THEN 'Next 40%' ELSE 'Bottom half' END AS "Year 1 size",
    CASE WHEN s.decile IS NULL THEN 4 WHEN s.decile = 1 THEN 1 WHEN s.decile <= 5 THEN 2 ELSE 3 END AS "Size order",
    CASE WHEN s.decile IS NULL OR o.n IS NULL THEN 'Did not buy in Year 1' WHEN o.n = 1 THEN '1 order' WHEN o.n = 2 THEN '2 orders' WHEN o.n <= 5 THEN '3 to 5' ELSE '6 or more' END AS "Year 1 orders",
    CASE WHEN s.decile IS NULL OR o.n IS NULL THEN 5 WHEN o.n = 1 THEN 1 WHEN o.n = 2 THEN 2 WHEN o.n <= 5 THEN 3 ELSE 4 END AS "Orders order"
FROM dim_customer c
LEFT JOIN customer_groups g USING (customer_id) LEFT JOIN sized s USING (customer_id) LEFT JOIN ordered o USING (customer_id);

CREATE OR REPLACE VIEW report_products AS
SELECT product_code AS "Product code", product_name AS "Product" FROM dim_product;

CREATE OR REPLACE VIEW report_countries AS SELECT country AS "Country" FROM dim_country;

CREATE OR REPLACE VIEW report_dates AS
SELECT date AS "Date", business_year AS "Business year", month_name AS "Month", CAST(business_month_no AS INTEGER) AS "Month order" FROM dim_date;

CREATE OR REPLACE VIEW report_warning AS
SELECT CASE CAST(snap AS VARCHAR) WHEN '2010-12-01' THEN 'From December 2010' ELSE 'From June 2011' END AS "Checked",
    CASE left(level, 1) WHEN 'a' THEN 'Up to usual gap' WHEN 'b' THEN '1 to 2 times' WHEN 'c' THEN '2 to 3 times' ELSE 'Over 3 times' END AS "Quiet for",
    ascii(level) - 96 AS "Quiet order", CAST(customers AS INTEGER) AS "Customers", CAST(stopped AS INTEGER) AS "Stopped"
FROM read_csv('results/q4_signs.csv') WHERE sign LIKE '1.%';

CREATE OR REPLACE VIEW report_shrinking AS
SELECT CAST(customer_id AS VARCHAR) AS "Customer", country AS "Country",
    CAST(year_1 AS DOUBLE) AS "Year 1", CAST(year_2 AS DOUBLE) AS "Year 2", CAST(fall AS DOUBLE) AS "Fall", CAST(last_order_date AS DATE) AS "Last order",
    CAST(days_quiet AS INTEGER) AS "Days quiet", CASE WHEN days_quiet > 90 THEN 'First' ELSE 'Next' END AS "Call",
    -- accounts that have also gone quiet come first, then by size of fall
    CAST(row_number() OVER (ORDER BY days_quiet <= 90, priority) AS INTEGER) AS "Priority"
FROM read_csv('results/q8_shrinking_accounts.csv');

CREATE OR REPLACE VIEW report_quiet AS
SELECT CAST(priority AS INTEGER) AS "Priority", CAST(customer_id AS VARCHAR) AS "Customer", country AS "Country",
    CAST(net_revenue_12m AS DOUBLE) AS "Last 12 months", CAST(last_order AS DATE) AS "Last order",
    CAST(days_quiet AS INTEGER) AS "Days quiet", CAST(usual_gap_days AS INTEGER) AS "Usual gap"
FROM read_csv('results/q8_list.csv');
