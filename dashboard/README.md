# Dashboards

`index.html` is the browser version: the same four pages in one file, with a country filter, a customer group filter and clickable countries. `build_html.py` writes it from `template.html` and the Power BI tables.

## Power BI report

`Revenue_Leakage.pbip` has four pages. The figures were checked against the SQL results: revenue, orders, every customer group, the warning sign and the country changes all match.

**Overview**
![Overview page](images/overview.png)

**Customers**
![Customers page](images/customers.png)

**Products and countries**
![Products and countries page](images/products_and_countries.png)

**Who to contact**
![Who to contact page](images/who_to_contact.png)

### Open it
1. Run `python build.py`, `python run_questions.py` and `python dashboard/build_report.py` from the project folder.
2. Open `Revenue_Leakage.pbip` in Power BI Desktop.
3. Choose Transform data > Edit parameters, set `DataFolder` to the full path of `data/processed`, and refresh.

### Data model
A star schema: `Sales` (one row per invoice line) joined to `Customers`, `Products`, `Countries` and `Dates`. `Warning sign`, `Shrinking accounts` and `Quiet customers` are finished results from SQL and stand alone, so the filters do not change them.

Customer groups are set once per customer across the whole shop. With a country selected, "customers lost" counts lost customers who had bought in that country.

The report is written by `build_report.py`, which holds every DAX measure in one place.
