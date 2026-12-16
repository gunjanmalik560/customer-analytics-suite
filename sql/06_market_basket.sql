-- =====================================================================
-- 06 · Market basket analysis (product pairs)
-- Support, confidence and lift for product pairs bought in the same order.
-- Minimum support: pair must appear in at least 300 orders.
-- =====================================================================

-- One row per product per order
CREATE TABLE baskets AS
SELECT DISTINCT invoice, stock_code
FROM online_retail_clean;

CREATE INDEX idx_baskets_invoice ON baskets (invoice);

-- Product lookup: most common name + number of orders containing it
CREATE TABLE products AS
SELECT
    stock_code,
    MODE() WITHIN GROUP (ORDER BY description) AS product_name,
    COUNT(DISTINCT invoice)                    AS orders
FROM online_retail_clean
GROUP BY stock_code;

-- All product pairs in the same order (self-join, ~16.8M combinations)
CREATE TABLE product_pairs AS
SELECT
    a.stock_code AS product_a,
    b.stock_code AS product_b,
    COUNT(*)     AS pair_orders
FROM baskets a
JOIN baskets b
  ON  a.invoice    = b.invoice
  AND a.stock_code < b.stock_code      -- no self-pairs, no duplicate (A,B)/(B,A)
GROUP BY a.stock_code, b.stock_code
HAVING COUNT(*) >= 300;

-- Association metrics
CREATE VIEW basket_rules AS
SELECT
    p.product_a,
    pa.product_name                                              AS product_a_name,
    p.product_b,
    pb.product_name                                              AS product_b_name,
    p.pair_orders,
    ROUND(100.0 * p.pair_orders / t.total_orders, 2)             AS support_pct,
    ROUND(100.0 * p.pair_orders / pa.orders, 1)                  AS conf_a_to_b_pct,
    ROUND(100.0 * p.pair_orders / pb.orders, 1)                  AS conf_b_to_a_pct,
    ROUND(p.pair_orders::NUMERIC * t.total_orders
          / (pa.orders * pb.orders), 1)                          AS lift
FROM product_pairs p
JOIN products pa ON pa.stock_code = p.product_a
JOIN products pb ON pb.stock_code = p.product_b
CROSS JOIN (SELECT COUNT(DISTINCT invoice) AS total_orders FROM baskets) t;

-- 423 pairs
SELECT COUNT(*) FROM basket_rules;

-- Most frequent pairs
SELECT product_a_name, product_b_name, pair_orders, support_pct,
       conf_a_to_b_pct, conf_b_to_a_pct, lift
FROM basket_rules
ORDER BY pair_orders DESC
LIMIT 10;

-- Strongest pairs
SELECT product_a_name, product_b_name, pair_orders,
       conf_a_to_b_pct, conf_b_to_a_pct, lift
FROM basket_rules
ORDER BY lift DESC
LIMIT 10;
