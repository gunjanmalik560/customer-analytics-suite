-- =====================================================================
-- 02 · Data quality report and cleaning
-- =====================================================================

-- Data quality report on the raw table
SELECT
    COUNT(*)                                             AS total_rows,
    COUNT(*) FILTER (WHERE customer_id IS NULL)          AS missing_customer,
    COUNT(*) FILTER (WHERE invoice LIKE 'C%')            AS cancelled,
    COUNT(*) FILTER (WHERE quantity <= 0)                AS zero_or_negative_qty,
    COUNT(*) FILTER (WHERE price <= 0)                   AS zero_or_negative_price,
    COUNT(*) - (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM online_retail_raw) d)
                                                         AS duplicate_rows
FROM online_retail_raw;
-- 1,067,371 | 243,007 | 19,494 | 22,950 | 6,225 | 34,335

-- Clean table: valid product sales with a known customer
CREATE TABLE online_retail_clean AS
SELECT DISTINCT
    invoice,
    stock_code,
    TRIM(description)       AS description,
    quantity,
    invoice_date,
    price,
    customer_id::INT        AS customer_id,
    country,
    quantity * price        AS line_revenue
FROM online_retail_raw
WHERE customer_id IS NOT NULL                 -- rule 1: customer must be known
  AND invoice NOT LIKE 'C%'                   -- rule 2: no cancellations
  AND quantity > 0                            -- rule 3: no returns/adjustments
  AND price > 0                               -- rule 4: no free/error rows
  AND UPPER(stock_code) NOT IN (              -- rule 5: products only
        'POST','DOT','M','C2','C3','D','S','B','CRUK','PADS',
        'BANK CHARGES','ADJUST','ADJUST2','AMAZONFEE',
        'TEST001','TEST002','GIFT')
  AND UPPER(stock_code) NOT LIKE 'GIFT\_%';   -- rule 5b: gift vouchers

CREATE INDEX idx_clean_customer ON online_retail_clean (customer_id);
CREATE INDEX idx_clean_invoice  ON online_retail_clean (invoice);
CREATE INDEX idx_clean_date     ON online_retail_clean (invoice_date);

-- Validation
SELECT
    COUNT(*)                        AS rows,
    COUNT(DISTINCT customer_id)     AS customers,
    COUNT(DISTINCT invoice)         AS orders,
    ROUND(SUM(line_revenue), 2)     AS total_revenue
FROM online_retail_clean;
-- 776,579 | 5,852 | 36,594 | 17,068,582.72
