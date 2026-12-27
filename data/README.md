# Data source

**Online Retail II**, by Daqing Chen, UCI Machine Learning Repository. https://doi.org/10.24432/C5CG6D

Licence: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). It can be shared and adapted with credit; changes must be stated.

- File: `raw/online_retail_II.xlsx`, two sheets, 1,067,371 rows
- Period: 1 December 2009 to 9 December 2011
- One row is one product line on one invoice
- Downloaded 27 December 2026. SHA-256: `bcbe73b35f5b7babf197fb0cb983a11f5d9ff929078d4aa53d171b1f2df2e980`

| Column (as in the file) | Meaning |
|---|---|
| Invoice | Invoice number. A leading "C" means a cancellation |
| StockCode | Product code. Some codes are not products, such as postage and fees |
| Description | Product name |
| Quantity | Units on the line. Negative on cancellations |
| InvoiceDate | Date and time of the invoice |
| Price | Price per unit in pounds sterling |
| Customer ID | Customer number. Blank on about 23% of rows |
| Country | Customer's country |

The raw file is never edited. Cleaned tables go in `processed/`, which `build.py` creates.
