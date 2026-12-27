# Swiggy Sales Analysis | PostgreSQL SQL Project

A portfolio project demonstrating how raw food-delivery records can be cleaned, modeled, and analyzed using **PostgreSQL** to support business reporting.

## Project Overview

This project explores order activity, recorded sales value, restaurant and cuisine performance, location trends, price distribution, and ratings. It follows a practical analytics workflow: **data quality checks → dimensional modeling → KPI development → business analysis**.

## Business Objectives

- Check missing, blank, and duplicate records before analysis.
- Build a star schema for reusable reporting.
- Calculate core performance indicators.
- Understand order and sales patterns by time and geography.
- Compare restaurants, cuisines, dishes, price ranges, and ratings.

## Tools and Skills

- **Database:** PostgreSQL
- **Language:** SQL
- **Techniques:** CTEs, `ROW_NUMBER()`, joins, aggregation, `CASE`, date functions, foreign keys, and dimensional modeling
- **Reporting readiness:** Star-schema design suitable for downstream BI tools

## Data Model

The staging table is `swiggy`. The analytical model includes:

| Table | Purpose |
| --- | --- |
| `fact_swiggy_orders` | Recorded price, rating, rating count, and dimension keys |
| `dim_date` | Date, year, month, quarter, day, and week |
| `dim_location` | State, city, and location |
| `dim_restaurant` | Restaurant name |
| `dim_category` | Cuisine/category |
| `dim_dish` | Dish name |

Each fact record links to the five dimension tables using foreign keys.

## Data Cleaning

The SQL script includes:

1. **NULL checks** across key columns.
2. **Blank-string checks** for descriptive attributes.
3. **Duplicate detection** using `ROW_NUMBER()` partitioned by business fields.
4. **Duplicate removal** using PostgreSQL's `ctid` to retain one copy of matching records.

> Validate the intended order-level grain before deleting duplicates: identical-looking rows are not necessarily duplicate business orders.

## KPIs

| KPI | SQL approach |
| --- | --- |
| Total orders / records | `COUNT(*)` |
| Total recorded sales (INR million) | `SUM(price) / 1000000` |
| Average dish price | `AVG(price)` |
| Average rating | `AVG(rating)` |

**Metric caveat:** The original script counts fact rows as orders and sums `price` as revenue. These interpretations should be confirmed against the source data, particularly if rows represent individual dishes rather than unique orders.

## Business Analysis Questions

### Time-based analysis
- How do monthly order counts and recorded sales change?
- How do quarterly and annual order counts compare?
- Which weekdays have the highest order activity?
- How can year-over-year order growth be calculated?

### Location-based analysis
- Which 10 cities have the most orders?
- Which 10 cities have the highest recorded sales?
- How much does each state contribute to total recorded sales?

### Food and restaurant analysis
- Which restaurants lead in order volume and recorded sales?
- Which categories lead in order volume and recorded sales?
- Which dishes are ordered most often?
- How do cuisine order volumes compare with average ratings?

### Pricing and ratings
- How are recorded prices distributed across price bands?
- How frequently does each rating occur?

## Example: Month-over-Month Order Growth (%)

The original SQL script reports annual order totals. The following **optional enhancement** calculates growth against the previous available month:

```sql
WITH monthly_orders AS (
    SELECT
        d.month_name,
        COUNT(f.order_id) AS total_orders
    FROM fact_swiggy_orders AS f
    JOIN dim_date AS d
        ON f.dateid = d.dateid
    GROUP BY d.month_name
)
SELECT
    month_name,
    total_orders,
    LAG(total_orders) OVER (ORDER BY month_name) AS previous_month_orders,
    ROUND(
        (total_orders - LAG(total_orders) OVER (ORDER BY month_name))
        * 100.0 /
        NULLIF(LAG(total_orders) OVER (ORDER BY month_name), 0),
        2
    ) AS mom_growth_percentage
FROM monthly_orders
ORDER BY month_name;

```

## Repository Files

```text
Swiggy-Sales-Analysis-SQL/
│
├── Business_Requirements.docx
│   └── Business objectives, requirements, and star schema
│
├── README.md
│   └── Project overview and documentation
│
├── Swiggy Project.sql
│   └── SQL queries for data cleaning, modeling, and analysis
│
├── Swiggy_Project_Report.docx
│   └── Detailed project report with SQL explanations
│
└── swiggy_data.xlsx.csv
    └── Raw dataset used for analysis

```

## Project Outcomes and Interpretation

This project provides:

- A repeatable approach to validating and preparing transactional records.
- A five-dimension star schema and central fact table for analysis.
- SQL queries for KPIs, time trends, location contribution, food performance, price bands, and rating distributions.
- A foundation for a business intelligence dashboard once data and query outputs are validated.

## Author

**Abhishek Gupta**  
SQL Data Analytics Portfolio Project

---

*Project documentation based on `Swiggy Project.sql` and `Business Requirements.docx`.*
