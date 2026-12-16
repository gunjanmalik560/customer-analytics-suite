-- =====================================================================
-- 04 · RFM segmentation
-- Snapshot date: 2011-12-10 (day after the last invoice).
-- Frequency uses fixed thresholds because 28% of customers have exactly
-- one order and NTILE would split identical customers into different scores.
-- =====================================================================

CREATE VIEW customer_rfm AS
WITH customer_stats AS (
    SELECT
        customer_id,
        MAX(invoice_date)::DATE                           AS last_purchase_date,
        ('2011-12-10'::DATE - MAX(invoice_date)::DATE)    AS recency_days,
        COUNT(DISTINCT invoice)                           AS frequency,
        ROUND(SUM(line_revenue), 2)                       AS monetary
    FROM online_retail_clean
    GROUP BY customer_id
),
scores AS (
    SELECT
        *,
        NTILE(5) OVER (ORDER BY recency_days DESC, customer_id) AS r_score,
        CASE
            WHEN frequency >= 10 THEN 5
            WHEN frequency >= 5  THEN 4
            WHEN frequency >= 3  THEN 3
            WHEN frequency  = 2  THEN 2
            ELSE 1
        END                                                     AS f_score,
        NTILE(5) OVER (ORDER BY monetary, customer_id)          AS m_score
    FROM customer_stats
)
SELECT
    *,
    CONCAT(r_score, f_score, m_score) AS rfm_code,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 3 THEN 'Loyal'
        WHEN r_score >= 4 AND f_score <= 2 THEN 'Promising'
        WHEN r_score <= 2 AND f_score >= 4 THEN 'At Risk'
        WHEN r_score  = 3 AND f_score <= 2 THEN 'Need Attention'
        WHEN r_score <= 2 AND f_score  = 3 THEN 'Hibernating'
        ELSE 'Lost'
    END AS segment
FROM scores;

-- Segment summary
SELECT
    segment,
    COUNT(*)                                                     AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)           AS pct_customers,
    ROUND(SUM(monetary))                                         AS revenue,
    ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS pct_revenue,
    ROUND(AVG(recency_days))                                     AS avg_recency_days,
    ROUND(AVG(frequency), 1)                                     AS avg_orders,
    ROUND(AVG(monetary))                                         AS avg_spend
FROM customer_rfm
GROUP BY segment
ORDER BY revenue DESC;

-- Win-back list for marketing
SELECT customer_id, last_purchase_date, recency_days, frequency, monetary
FROM customer_rfm
WHERE segment = 'At Risk'
ORDER BY monetary DESC;
