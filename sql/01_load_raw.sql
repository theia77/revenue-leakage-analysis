-- Load both sheets exactly as they are in the workbook, all columns as text.
-- raw_line_id keeps every row traceable back to the file.
INSTALL excel;
LOAD excel;

CREATE OR REPLACE TABLE raw_2009_2010 AS
SELECT * FROM read_xlsx('data/raw/online_retail_II.xlsx', sheet = 'Year 2009-2010', header = true, all_varchar = true);

CREATE OR REPLACE TABLE raw_2010_2011 AS
SELECT * FROM read_xlsx('data/raw/online_retail_II.xlsx', sheet = 'Year 2010-2011', header = true, all_varchar = true);

CREATE OR REPLACE TABLE raw_lines AS
SELECT row_number() OVER () AS raw_line_id, *
FROM (
    SELECT 1 AS sheet_no, * FROM raw_2009_2010
    UNION ALL
    SELECT 2 AS sheet_no, * FROM raw_2010_2011
);

DROP TABLE raw_2009_2010;
DROP TABLE raw_2010_2011;
