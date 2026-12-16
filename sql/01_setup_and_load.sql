-- =====================================================================
-- 01 · Setup and load
-- Database: customer_analytics (PostgreSQL)
-- Source:   Online Retail II, UCI Machine Learning Repository
-- =====================================================================

-- Raw table: data kept exactly as delivered (never edited)
CREATE TABLE online_retail_raw (
    invoice       TEXT,          -- TEXT because cancelled invoices start with 'C'
    stock_code    TEXT,          -- TEXT because some codes contain letters
    description   TEXT,
    quantity      INTEGER,
    invoice_date  TIMESTAMP,
    price         NUMERIC(10,2),
    customer_id   NUMERIC,       -- stored as 13085.0 in the file; cast to INT later
    country       TEXT
);

-- Load from psql (PSQL Tool in pgAdmin):
-- \copy online_retail_raw FROM 'C:/data/online_retail_II.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
-- Result: COPY 1067371
