# Data dictionary

The cleaned data is a star schema: one fact table and four dimensions. `build.py` creates the tables and saves each one in `data/processed/`. The columns of the raw file are described in [the data source page](../data/README.md).

```mermaid
erDiagram
    dim_customer ||--o{ fact_order_lines : "customer_id"
    dim_product ||--o{ fact_order_lines : "product_code"
    dim_country ||--o{ fact_order_lines : "country"
    dim_date ||--o{ fact_order_lines : "date = invoice_date"

    fact_order_lines {
        bigint line_id PK
        varchar invoice_no
        date invoice_date FK
        timestamp invoice_ts
        integer customer_id FK
        varchar product_code FK
        varchar country FK
        varchar line_type
        integer quantity
        decimal unit_price
        decimal amount
        boolean is_quick_reversal
    }
    dim_customer {
        integer customer_id PK
        varchar customer_label
        varchar latest_country
        date first_order_date
        date last_order_date
    }
    dim_product {
        varchar product_code PK
        varchar product_name
    }
    dim_country {
        varchar country PK
        boolean is_home_market
    }
    dim_date {
        date date PK
        date month_start
        varchar month_label
        varchar business_year
        bigint business_month_no
        varchar month_name
    }
```

## fact_order_lines
One row per line on an invoice. 1,032,961 rows.

| Column | Meaning |
|---|---|
| `line_id` | Row number from the raw file, unique |
| `invoice_no` | Invoice number. Starts with "C" on a cancellation |
| `invoice_date` | Date of the invoice |
| `invoice_ts` | Date and time of the invoice |
| `customer_id` | Customer number. 0 means none was recorded |
| `product_code` | Product code, in capitals with spaces removed |
| `country` | Country on this order |
| `line_type` | `sale` or `cancellation` |
| `quantity` | Units. Negative on cancellations |
| `unit_price` | Price per unit in pounds |
| `amount` | Quantity x unit price in pounds. Negative on cancellations, so the sum is net revenue |
| `is_quick_reversal` | True on a cancellation made within 24 hours of the sale, and on the sale it undoes |

## dim_customer
One row per customer. 5,875 customers, plus customer 0 for "no customer recorded".

| Column | Meaning |
|---|---|
| `customer_id` | Customer number |
| `customer_label` | The number as text, or "No customer recorded" |
| `latest_country` | Country on the latest order. 13 customers appear under two countries |
| `first_order_date` | First sale in the data. Earlier orders are not known |
| `last_order_date` | Last sale in the data |

## dim_product
One row per product. 4,735 rows.

| Column | Meaning |
|---|---|
| `product_code` | Product code |
| `product_name` | The name used most often for this code |

## dim_country
One row per country. 43 rows.

| Column | Meaning |
|---|---|
| `country` | Country name, as in the file apart from four made standard |
| `is_home_market` | True for the United Kingdom |

## dim_date
One row per day, 1 December 2009 to 31 December 2011. 761 rows.

| Column | Meaning |
|---|---|
| `date` | Day |
| `month_start` | First day of the month |
| `month_label` | Month and year, such as "Dec 2009" |
| `business_year` | `Year 1`, `Year 2` or `After Year 2`. Years run December to November |
| `business_month_no` | Month order within the business year. December is 1 |
| `month_name` | Short month name, such as "Dec" |

The Power BI report uses the same star with readable names (`Sales`, `Customers`, `Products`, `Countries`, `Dates`), and adds the customer group to each customer.
