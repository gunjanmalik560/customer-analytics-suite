-- =====================================================================
-- 03 · Monthly cohort retention
-- Cohort = month of a customer's first purchase.
-- December 2011 is excluded because it holds only 9 days of data.
-- =====================================================================

CREATE VIEW cohort_retention AS
WITH orders AS (
    SELECT DISTINCT
        customer_id,
        DATE_TRUNC('month', invoice_date)::DATE AS order_month
    FROM online_retail_clean
    WHERE invoice_date < '2011-12-01'
),
first_purchase AS (
    SELECT customer_id, MIN(order_month) AS cohort_month
    FROM orders
    GROUP BY customer_id
),
activity AS (
    SELECT
        o.customer_id,
        f.cohort_month,
        ( (EXTRACT(YEAR  FROM o.order_month) - EXTRACT(YEAR  FROM f.cohort_month)) * 12
        + (EXTRACT(MONTH FROM o.order_month) - EXTRACT(MONTH FROM f.cohort_month)) )::INT
            AS month_number
    FROM orders o
    JOIN first_purchase f USING (customer_id)
),
cohort_counts AS (
    SELECT cohort_month, month_number, COUNT(DISTINCT customer_id) AS active_customers
    FROM activity
    GROUP BY cohort_month, month_number
)
SELECT
    cohort_month,
    month_number,
    active_customers,
    FIRST_VALUE(active_customers) OVER (PARTITION BY cohort_month ORDER BY month_number) AS cohort_size,
    ROUND(100.0 * active_customers
          / FIRST_VALUE(active_customers) OVER (PARTITION BY cohort_month ORDER BY month_number), 1)
        AS retention_pct
FROM cohort_counts;

-- Average retention across cohorts
SELECT month_number, ROUND(AVG(retention_pct), 1) AS avg_retention_pct
FROM cohort_retention
WHERE month_number IN (1, 3, 6, 12)
GROUP BY month_number
ORDER BY month_number;
-- 1: 21.3% | 3: 22.0% | 6: 18.5% | 12: 19.6%
