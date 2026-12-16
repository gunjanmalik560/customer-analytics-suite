-- =====================================================================
-- 05 · 12-month customer lifetime value (revenue-based)
-- Only customers whose first purchase was in Jan–Dec 2010, so every
-- customer has a complete 12-month window. Dec 2009 cohort excluded
-- (left-censored: data starts mid-relationship).
-- =====================================================================

CREATE VIEW customer_clv_12m AS
WITH first_order AS (
    SELECT DISTINCT ON (customer_id)
        customer_id,
        DATE_TRUNC('month', invoice_date)::DATE AS cohort_month,
        country
    FROM online_retail_clean
    ORDER BY customer_id, invoice_date
)
SELECT
    f.customer_id,
    f.cohort_month,
    f.country,
    COUNT(DISTINCT o.invoice)        AS orders_12m,
    ROUND(SUM(o.line_revenue), 2)    AS clv_12m
FROM first_order f
JOIN online_retail_clean o
  ON  o.customer_id  = f.customer_id
  AND o.invoice_date < f.cohort_month + INTERVAL '12 months'
WHERE f.cohort_month BETWEEN '2010-01-01' AND '2010-12-01'
GROUP BY f.customer_id, f.cohort_month, f.country;

-- Overall
SELECT
    COUNT(*)                                                         AS customers,
    ROUND(AVG(clv_12m), 2)                                           AS avg_clv,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY clv_12m)::NUMERIC, 2) AS median_clv,
    ROUND(AVG(orders_12m), 2)                                        AS avg_orders
FROM customer_clv_12m;
-- 3,364 | £1,433.63 | £679.91 | 3.68

-- Cumulative value curve (month 0 → 11)
WITH base AS (
    SELECT
        ( (EXTRACT(YEAR  FROM o.invoice_date) - EXTRACT(YEAR  FROM c.cohort_month)) * 12
        + (EXTRACT(MONTH FROM o.invoice_date) - EXTRACT(MONTH FROM c.cohort_month)) )::INT AS month_number,
        o.line_revenue
    FROM customer_clv_12m c
    JOIN online_retail_clean o
      ON  o.customer_id  = c.customer_id
      AND o.invoice_date < c.cohort_month + INTERVAL '12 months'
)
SELECT
    month_number,
    ROUND(SUM(SUM(line_revenue)) OVER (ORDER BY month_number)
          / (SELECT COUNT(*) FROM customer_clv_12m), 0) AS avg_cumulative_clv
FROM base
GROUP BY month_number
ORDER BY month_number;

-- By cohort month
SELECT cohort_month, COUNT(*) AS customers,
       ROUND(AVG(clv_12m)) AS avg_clv,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY clv_12m)::NUMERIC) AS median_clv
FROM customer_clv_12m
GROUP BY cohort_month
ORDER BY cohort_month;

-- By country (min. 20 customers)
SELECT country, COUNT(*) AS customers,
       ROUND(AVG(clv_12m)) AS avg_clv,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY clv_12m)::NUMERIC) AS median_clv
FROM customer_clv_12m
GROUP BY country
HAVING COUNT(*) >= 20
ORDER BY avg_clv DESC;

-- One-time vs repeat buyers
SELECT
    CASE WHEN orders_12m > 1 THEN 'Repeat buyer' ELSE 'One-time buyer' END AS buyer_type,
    COUNT(*)               AS customers,
    ROUND(AVG(clv_12m))    AS avg_clv
FROM customer_clv_12m
GROUP BY 1;
-- One-time: 1,019 · £352 | Repeat: 2,345 · £1,903
