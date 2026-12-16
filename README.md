# Customer Analytics Suite

**End-to-end customer analytics on 1M+ e-commerce transactions using PostgreSQL and Power BI: data cleaning, cohort retention, RFM segmentation, customer lifetime value and market basket analysis.**

![Dashboard overview](screenshots/dashboard_overview.png)

---

## The business problem

A UK online gift and homeware retailer has two years of sales data but little understanding of its customers. This project answers four questions the business would ask:

1. **Do customers come back?** (Cohort retention)
2. **Who are our most valuable customers, and who are we losing?** (RFM segmentation)
3. **How much is a new customer worth?** (12-month customer lifetime value)
4. **Which products are bought together?** (Market basket analysis)

## Key findings

| # | Finding | Evidence |
|---|---|---|
| 1 | **~79% of new customers don't return the following month**, but retention then holds steady at about **20%**, a loyal core of repeat buyers | Avg month-1 retention 21.3%, month-12 retention 19.6% |
| 2 | **24% of customers generate 68% of revenue** | Champions segment: 1,390 customers, £11.7M |
| 3 | **287 high-value customers have gone quiet** | "At Risk" segment: about 9 orders and £3,318 each on average, last purchase about 11 months ago, £952K in historic revenue |
| 4 | **Repeat buyers are worth 5.4× more than one-time buyers** in their first year | £1,903 vs £352 average 12-month value |
| 5 | **Customers acquired in Oct–Dec are worth less** (holiday gift buyers) | Jan 2010 cohort: £2,076 avg CLV vs Nov 2010: £928 |
| 6 | **Products from the same collection sell together** | Matching items show lift up to 62× (e.g. Poppy's Playhouse rooms, key fob sets) |

**The overall story:** most customers buy once and leave; those who return become Champions and drive most of the revenue; and each returning customer is worth about 5× more. **The biggest lever for this business is the second purchase.**

## Recommendations

1. **Win back At Risk customers first.** A small, high-value list (287 customers). Recovering 10% would bring back about £95K.
2. **Drive the second order.** A targeted offer within 30 days of a customer's first purchase, aimed at the ~30% who never return.
3. **Bundle collections.** "Complete the set" offers and cart recommendations for high-lift product sets.
4. **Judge Q4 campaigns on customer quality, not volume.** Holiday-season customers have lower lifetime value.
5. **Test European expansion carefully.** Germany and France show about 2× UK customer value, but on small samples (59 and 35 customers).

---

## Dashboard (Power BI)

| Page | What it shows |
|---|---|
| **Overview** | Revenue, orders, customers and AOV KPIs · monthly revenue trend · revenue by segment · top 10 countries · year and country slicers |
| **Retention** | Cohort retention heatmap · average retention curve (first 12 months) · month-1 and month-12 retention |
| **Customer Segments** | Share of customers vs share of revenue · RFM customer map (bubble chart) · revenue at risk |
| **Value & Products** | Median 12-month CLV · repeat vs one-time buyer value · CLV by acquisition month · top product pairs by lift |

![Retention](screenshots/dashboard_retention.png)
![Segments](screenshots/dashboard_customerSegment.png)
![Value and Products](screenshots/dashboard_value%26Products.png)

**Data model:** star schema with `Sales` as the fact table, joined to a DAX `Calendar` date table and the `RFM` customer table. Power BI connects directly to PostgreSQL (Import mode).

**DAX used:** `CALCULATE`, `ALL` (share-of-total), `DIVIDE`, `DISTINCTCOUNT`, `MEDIAN`, `FORMAT`, calculated columns and a generated calendar table.

---

## Data

- **Source:** [Online Retail II](https://archive.ics.uci.edu/dataset/502/online+retail+ii), UCI Machine Learning Repository
- **Period:** 1 Dec 2009 – 9 Dec 2011
- **Size:** 1,067,371 transaction lines · 5,942 customers · 43 countries

The raw data is not included in this repository due to its size (95 MB). Download it from the link above.

### Data quality and cleaning

| Issue | Rows | Action |
|---|---|---|
| Missing customer ID | 243,007 | Removed (cannot attribute to a customer) |
| Cancelled invoices (prefix "C") | 19,494 | Removed |
| Zero or negative quantity | 22,950 | Removed |
| Zero or negative price | 6,225 | Removed |
| Exact duplicate rows | 34,335 | Removed |
| Non-product codes (postage, fees, adjustments, vouchers) | 5,820 | Removed |

**Result:** 1.07M → **776,579 clean rows** · 5,852 customers · 36,594 orders · **£17.07M revenue**

---

## Methodology

### 1. Cohort retention (`sql/03_cohort_retention.sql`)
Customers are grouped by the month of their first purchase and tracked month by month. Built with CTEs, `DATE_TRUNC` and `FIRST_VALUE() OVER (PARTITION BY …)`.
- **December 2011 excluded:** only 9 days of data, which would make retention look like it was falling.
- **December 2009 cohort flagged as biased:** the data starts mid-relationship, so long-standing customers appear "new" (left-censoring).

### 2. RFM segmentation (`sql/04_rfm_segmentation.sql`)
Each customer is scored 1–5 on Recency, Frequency and Monetary value and mapped to 7 segments.
- Recency and Monetary use `NTILE(5)` with a deterministic tie-breaker.
- **Frequency uses fixed thresholds** (1, 2, 3–4, 5–9, 10+ orders). 28% of customers have exactly one order, and `NTILE` would arbitrarily split identical customers into different scores.

### 3. Customer lifetime value (`sql/05_customer_lifetime_value.sql`)
12-month revenue per customer, measured only for cohorts with a complete 12-month window (Jan–Dec 2010).
- The **median (£680)** is reported alongside the mean (£1,434) because a few large wholesale buyers skew the average.
- CLV is **revenue-based**. With a 30% gross margin assumption, typical 12-month customer value would be about £204.

### 4. Market basket analysis (`sql/06_market_basket.sql`)
A self-join on orders finds every product pair bought together (~16.8M combinations), keeping pairs that appear in at least 300 orders to avoid chance patterns. Support, confidence (both directions) and lift are calculated for 423 pairs.
- **High-support pairs** (e.g. red and white hanging heart T-light holders, 1,155 orders) suit bundles.
- **High-lift pairs** (e.g. matching coffee mugs, lift 62) suit recommendations.

---

## Repository structure

```
customer-analytics-suite/
├── README.md
├── sql/
│   ├── 01_setup_and_load.sql
│   ├── 02_data_cleaning.sql
│   ├── 03_cohort_retention.sql
│   ├── 04_rfm_segmentation.sql
│   ├── 05_customer_lifetime_value.sql
│   └── 06_market_basket.sql
├── dashboard/
│   └── Customer_Analytics_Suite.pbix
└── screenshots/
```

## How to reproduce

1. Install PostgreSQL and create a database called `customer_analytics`.
2. Download the Online Retail II CSV from UCI.
3. Run the SQL files in order (`01` → `06`). Update the file path in `01_setup_and_load.sql`.
4. Open `dashboard/Customer_Analytics_Suite.pbix` in Power BI Desktop and point the PostgreSQL connection to `localhost` / `customer_analytics`.

## Tools

**PostgreSQL** (CTEs, window functions, self-joins, `FILTER`, `DISTINCT ON`, `PERCENTILE_CONT`, `MODE()`, views, indexes) · **Power BI** (Power Query, DAX, star schema, conditional formatting, custom theme) · **pgAdmin**

---

**Author:** Gunjan Malik · [GitHub](https://github.com/gunjanmalik560) · gunjanmalik648@gmail.com
# Customer Analytics Suite

**End-to-end customer analytics on 1M+ e-commerce transactions using PostgreSQL and Power BI: data cleaning, cohort retention, RFM segmentation, customer lifetime value and market basket analysis.**

![Dashboard overview](screenshots/dashboard_overview.png)

---

## The business problem

A UK online gift and homeware retailer has two years of sales data but little understanding of its customers. This project answers four questions the business would ask:

1. **Do customers come back?** (Cohort retention)
2. **Who are our most valuable customers, and who are we losing?** (RFM segmentation)
3. **How much is a new customer worth?** (12-month customer lifetime value)
4. **Which products are bought together?** (Market basket analysis)

## Key findings

| # | Finding | Evidence |
|---|---|---|
| 1 | **~79% of new customers don't return the following month**, but retention then holds steady at about **20%**, a loyal core of repeat buyers | Avg month-1 retention 21.3%, month-12 retention 19.6% |
| 2 | **24% of customers generate 68% of revenue** | Champions segment: 1,390 customers, £11.7M |
| 3 | **287 high-value customers have gone quiet** | "At Risk" segment: about 9 orders and £3,318 each on average, last purchase about 11 months ago, £952K in historic revenue |
| 4 | **Repeat buyers are worth 5.4× more than one-time buyers** in their first year | £1,903 vs £352 average 12-month value |
| 5 | **Customers acquired in Oct–Dec are worth less** (holiday gift buyers) | Jan 2010 cohort: £2,076 avg CLV vs Nov 2010: £928 |
| 6 | **Products from the same collection sell together** | Matching items show lift up to 62× (e.g. Poppy's Playhouse rooms, key fob sets) |

**The overall story:** most customers buy once and leave; those who return become Champions and drive most of the revenue; and each returning customer is worth about 5× more. **The biggest lever for this business is the second purchase.**

## Recommendations

1. **Win back At Risk customers first.** A small, high-value list (287 customers). Recovering 10% would bring back about £95K.
2. **Drive the second order.** A targeted offer within 30 days of a customer's first purchase, aimed at the ~30% who never return.
3. **Bundle collections.** "Complete the set" offers and cart recommendations for high-lift product sets.
4. **Judge Q4 campaigns on customer quality, not volume.** Holiday-season customers have lower lifetime value.
5. **Test European expansion carefully.** Germany and France show about 2× UK customer value, but on small samples (59 and 35 customers).

---

## Dashboard (Power BI)

| Page | What it shows |
|---|---|
| **Overview** | Revenue, orders, customers and AOV KPIs · monthly revenue trend · revenue by segment · top 10 countries · year and country slicers |
| **Retention** | Cohort retention heatmap · average retention curve (first 12 months) · month-1 and month-12 retention |
| **Customer Segments** | Share of customers vs share of revenue · RFM customer map (bubble chart) · revenue at risk |
| **Value & Products** | Median 12-month CLV · repeat vs one-time buyer value · CLV by acquisition month · top product pairs by lift |

![Retention](screenshots/dashboard_retention.png)
![Segments](screenshots/dashboard_segments.png)
![Value and Products](screenshots/dashboard_value_products.png)

**Data model:** star schema with `Sales` as the fact table, joined to a DAX `Calendar` date table and the `RFM` customer table. Power BI connects directly to PostgreSQL (Import mode).

**DAX used:** `CALCULATE`, `ALL` (share-of-total), `DIVIDE`, `DISTINCTCOUNT`, `MEDIAN`, `FORMAT`, calculated columns and a generated calendar table.

---

## Data

- **Source:** [Online Retail II](https://archive.ics.uci.edu/dataset/502/online+retail+ii), UCI Machine Learning Repository
- **Period:** 1 Dec 2009 – 9 Dec 2011
- **Size:** 1,067,371 transaction lines · 5,942 customers · 43 countries

The raw data is not included in this repository due to its size (95 MB). Download it from the link above.

### Data quality and cleaning

| Issue | Rows | Action |
|---|---|---|
| Missing customer ID | 243,007 | Removed (cannot attribute to a customer) |
| Cancelled invoices (prefix "C") | 19,494 | Removed |
| Zero or negative quantity | 22,950 | Removed |
| Zero or negative price | 6,225 | Removed |
| Exact duplicate rows | 34,335 | Removed |
| Non-product codes (postage, fees, adjustments, vouchers) | 5,820 | Removed |

**Result:** 1.07M → **776,579 clean rows** · 5,852 customers · 36,594 orders · **£17.07M revenue**

![Data quality report](screenshots/data_quality_report.png)

---

## Methodology

### 1. Cohort retention (`sql/03_cohort_retention.sql`)
Customers are grouped by the month of their first purchase and tracked month by month. Built with CTEs, `DATE_TRUNC` and `FIRST_VALUE() OVER (PARTITION BY …)`.
- **December 2011 excluded:** only 9 days of data, which would make retention look like it was falling.
- **December 2009 cohort flagged as biased:** the data starts mid-relationship, so long-standing customers appear "new" (left-censoring).

### 2. RFM segmentation (`sql/04_rfm_segmentation.sql`)
Each customer is scored 1–5 on Recency, Frequency and Monetary value and mapped to 7 segments.
- Recency and Monetary use `NTILE(5)` with a deterministic tie-breaker.
- **Frequency uses fixed thresholds** (1, 2, 3–4, 5–9, 10+ orders). 28% of customers have exactly one order, and `NTILE` would arbitrarily split identical customers into different scores.

### 3. Customer lifetime value (`sql/05_customer_lifetime_value.sql`)
12-month revenue per customer, measured only for cohorts with a complete 12-month window (Jan–Dec 2010).
- The **median (£680)** is reported alongside the mean (£1,434) because a few large wholesale buyers skew the average.
- CLV is **revenue-based**. With a 30% gross margin assumption, typical 12-month customer value would be about £204.

### 4. Market basket analysis (`sql/06_market_basket.sql`)
A self-join on orders finds every product pair bought together (~16.8M combinations), keeping pairs that appear in at least 300 orders to avoid chance patterns. Support, confidence (both directions) and lift are calculated for 423 pairs.
- **High-support pairs** (e.g. red and white hanging heart T-light holders, 1,155 orders) suit bundles.
- **High-lift pairs** (e.g. matching coffee mugs, lift 62) suit recommendations.

---

## Repository structure

```
customer-analytics-suite/
├── README.md
├── sql/
│   ├── 01_setup_and_load.sql
│   ├── 02_data_cleaning.sql
│   ├── 03_cohort_retention.sql
│   ├── 04_rfm_segmentation.sql
│   ├── 05_customer_lifetime_value.sql
│   └── 06_market_basket.sql
├── dashboard/
│   └── Customer_Analytics_Suite.pbix
└── screenshots/
```

## How to reproduce

1. Install PostgreSQL and create a database called `customer_analytics`.
2. Download the Online Retail II CSV from UCI.
3. Run the SQL files in order (`01` → `06`). Update the file path in `01_setup_and_load.sql`.
4. Open `dashboard/Customer_Analytics_Suite.pbix` in Power BI Desktop and point the PostgreSQL connection to `localhost` / `customer_analytics`.

## Tools

**PostgreSQL** (CTEs, window functions, self-joins, `FILTER`, `DISTINCT ON`, `PERCENTILE_CONT`, `MODE()`, views, indexes) · **Power BI** (Power Query, DAX, star schema, conditional formatting, custom theme) · **pgAdmin**

---

**Author:** Gunjan Malik · [GitHub](https://github.com/gunjanmalik560) · gunjanmalik648@gmail.com
