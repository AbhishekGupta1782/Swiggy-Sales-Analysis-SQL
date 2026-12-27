--SWIGGY PROJECT.....

CREATE TABLE swiggy(
state varchar(50),
city varchar(50),
order_date date,
restaurant_name varchar(150),
location varchar(100),
category varchar(150),
dish_name varchar(200),
price float,
rating float,
rating_count int
);

SELECT * FROM swiggy;

-- Check Null Value....

SELECT
SUM(CASE WHEN state IS NULL THEN 1 ELSE 0 END) AS null_state,
SUM(CASE WHEN city IS NULL THEN 1 ELSE 0 END) AS null_city,
SUM(CASE WHEN order_date IS NULL THEN 1 ELSE 0 END) AS null_order_date,
SUM(CASE WHEN restaurant_name IS NULL THEN 1 ELSE 0 END) AS restaurant_name,
SUM(CASE WHEN location IS NULL THEN 1 ELSE 0 END) AS null_location,
SUM(CASE WHEN category IS NULL THEN 1 ELSE 0 END) AS null_category,
SUM(CASE WHEN dish_name IS NULL THEN 1 ELSE 0 END) AS null_dish_name,
SUM(CASE WHEN price IS NULL THEN 1 ELSE 0 END) AS null_price,
SUM(CASE WHEN rating IS NULL THEN 1 ELSE 0 END) AS null_rating,
SUM(CASE WHEN rating_count IS NULL THEN 1 ELSE 0 END) AS null_rating_count
FROM swiggy;

--Blank/Empty String Check....

SELECT *
FROM swiggy
WHERE state = '' OR city = '' OR restaurant_name = '' OR location = '' OR category = '' OR dish_name = '';

--Duplicate Detection....

WITH Check_Duplicate AS
(
SELECT *,
ROW_NUMBER() OVER(PARTITION BY state, city, order_date, restaurant_name, location,
					category, dish_name, price, rating, rating_count) as row_number
FROM swiggy
)

SELECT*
FROM Check_Duplicate
WHERE row_number > 1;

--Remove Duplicate....

DELETE FROM swiggy
WHERE ctid IN (
    SELECT ctid
    FROM (
        SELECT ctid,
               ROW_NUMBER() OVER (
                   PARTITION BY state, city, order_date,
                                restaurant_name, location,
                                category, dish_name, price,
                                rating, rating_count
                   ORDER BY ctid
               ) AS rn
        FROM swiggy
    ) AS duplicates
    WHERE rn > 1
);

-- CREATE SCHEMA..............
-- DIMENSION TABLES....

--dim_date table....

CREATE TABLE dim_date(
dateid INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
full_date DATE,
year INT,
month INT,
month_name VARCHAR(20),
quarter INT,
day INT,
week INT
);

--dim_location table....

CREATE TABLE dim_location(
location_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
state VARCHAR(100),
city VARCHAR(100),
location VARCHAR(200)
);

--dim_restaurant table....

CREATE TABLE dim_restaurant(
restaurant_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
restaurant_name VARCHAR(200)
);

--dim_category table....

CREATE TABLE dim_category(
category_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
category VARCHAR(200)
);

--dim_dish table....

CREATE TABLE dim_dish(
dish_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
dish_name VARCHAR(200)
);

--FACTS TABLES....

CREATE TABLE fact_swiggy_orders(
order_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

dateid INT,
price DECIMAL(10,2),
rating DECIMAL(4,2),
rating_count INT,

location_id INT,
restaurant_id INT,
category_id INT,
dish_id INT,

FOREIGN KEY (dateid) REFERENCES dim_date(dateid),
FOREIGN KEY (location_id) REFERENCES dim_location(location_id),
FOREIGN KEY (restaurant_id) REFERENCES dim_restaurant(restaurant_id),
FOREIGN KEY (category_id) REFERENCES dim_category(category_id),
FOREIGN KEY (dish_id) REFERENCES dim_dish(dish_id)
);

--INSERT TABLES....

--dim_date....

INSERT INTO dim_date(full_date, year, month, month_name, quarter, day, week)
SELECT DISTINCT
    order_date,
    EXTRACT(YEAR FROM order_date) AS year,
    EXTRACT(MONTH FROM order_date) AS month,
    TO_CHAR(order_date, 'Month') AS month_name,
    EXTRACT(QUARTER FROM order_date) AS quarter,
    EXTRACT(DAY FROM order_date) AS day,
    EXTRACT(WEEK FROM order_date) AS week
FROM swiggy
WHERE order_date IS NOT NULL;

--dim_location....

INSERT INTO dim_location(state,city,location)
SELECT DISTINCT 
	state,
	city,
	location		
FROM swiggy;

--dim_restaurant....

INSERT INTO dim_restaurant(restaurant_name)
SELECT DISTINCT 
			restaurant_name
FROM swiggy;

--dim_category....

INSERT INTO dim_category(category)
SELECT DISTINCT 
			category
FROM swiggy;

--dim_dish....

INSERT INTO dim_dish(dish_name)
SELECT DISTINCT 
			dish_name
FROM swiggy;

--fact_swiggy_orders....

INSERT INTO fact_swiggy_orders
(
	dateid,
	price,
	rating,
	rating_count,
	location_id,
	restaurant_id,
	category_id,
	dish_id
)
SELECT 
	dd.dateid,
	s.price,
	s.rating,
	s.rating_count,

	dl.location_id,
	dr.restaurant_id,
	dc.category_id,
	dsh.dish_id
FROM swiggy s

JOIN dim_date dd
ON dd.full_date = s.order_date

JOIN dim_location dl
ON dl.state = s.state
AND dl.city = s.city
AND dl.location = s.location

JOIN dim_restaurant dr
on dr.restaurant_name = s.restaurant_name

JOIN dim_category dc
ON dc.category = s.category

JOIN dim_dish dsh
ON dsh.dish_name = s.dish_name
;

--KPI's....

--Total Orders

SELECT COUNT(*) AS total_orders
FROM fact_swiggy_orders;

--Total Revenue(INR Million)

SELECT CONCAT(CAST(SUM(price)/1000000 AS DECIMAL(10,2)),' ','M') AS total_revenue
FROM fact_swiggy_orders;

--Average Dish Price

SELECT CAST(AVG(price) AS DECIMAL(10,2)) AS avg_dish_price
FROM fact_swiggy_orders;

--Average Rating

SELECT CAST(AVG(rating) AS DECIMAL(4,1)) AS avg_rating
FROM fact_swiggy_orders;

--DEEP-DIVE BUSINESS ANALYSIS....
--Date-Based Analysis...

--Monthly Over Month order Growth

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

--Monthly Sales trends

SELECT 
	d.year,
	d.month,
	d.month_name,
	ROUND(SUM(f.price),2) AS total_revenue
FROM fact_swiggy_orders AS f
JOIN dim_date AS d
ON f.dateid = d.dateid
GROUP BY 1,2,3
ORDER BY 4 DESC;

--Quarterly Order Trends

SELECT 
	d.year,
	d.quarter,
	COUNT(f.order_id) AS total_orders
FROM fact_swiggy_orders AS f
JOIN dim_date AS d
ON f.dateid = d.dateid
GROUP BY 1,2
ORDER BY 3;

--Day-of-week patterns

SELECT 
	TO_CHAR(full_date, 'Day') AS week_name,
	COUNT(f.order_id) AS total_orders
FROM fact_swiggy_orders AS f
JOIN dim_date AS d
ON f.dateid = d.dateid
GROUP BY 1
ORDER BY 2 DESC;

--Location-Based Analysis...

--Top 10 Cities by Order Volume

SELECT l.city, COUNT(f.order_id) AS total_orders
FROM fact_swiggy_orders AS f
JOIN dim_location AS l
ON l.location_id = f.location_id
GROUP BY 1
ORDER BY 2 DESC
LIMIT 10;

--Top 10 Cities by Sales

SELECT l.city, SUM(f.price) AS total_revenue
FROM fact_swiggy_orders AS f
JOIN dim_location AS l
ON l.location_id = f.location_id
GROUP BY 1
ORDER BY 2 DESC
LIMIT 10;

--Revenue Contribution by States

SELECT l.state, 
		ROUND(SUM(f.price),2) AS total_revenue
FROM fact_swiggy_orders AS f
JOIN dim_location AS l
ON l.location_id = f.location_id
GROUP BY 1
ORDER BY 2 DESC;

--Revenue Contribution(%) by States

SELECT l.state, 
		ROUND(SUM(f.price),2) AS total_revenue,
		ROUND(SUM(f.price)/(SELECT SUM(price) FROM fact_swiggy_orders)*100,2) AS revenue_contributions
FROM fact_swiggy_orders AS f
JOIN dim_location AS l
ON l.location_id = f.location_id
GROUP BY 1
ORDER BY 2 DESC;

--Food Performance....
--Top 10 restaurants by orders

SELECT r.restaurant_name, COUNT(f.order_id) AS total_orders
FROM dim_restaurant AS r
JOIN fact_swiggy_orders AS f
ON r.restaurant_id = f.restaurant_id
GROUP BY 1
ORDER BY 2 DESC
LIMIT 10;

--Top 10 Restaurant by Revenue

SELECT r.restaurant_name, SUM(f.price) AS total_revenue
FROM dim_restaurant AS r
JOIN fact_swiggy_orders AS f
ON r.restaurant_id = f.restaurant_id
GROUP BY 1
ORDER BY 2 DESC
LIMIT 10;

--Top categories (Indian, Chinese, etc.)

SELECT c.category, SUM(f.price) AS total_revenue
FROM dim_category AS c
JOIN fact_swiggy_orders AS f
ON c.category_id = f.category_id
GROUP BY 1
ORDER BY 2 DESC;

--Top Categories by Orders

SELECT c.category, COUNT(f.order_id) AS total_orders
FROM dim_category AS c
JOIN fact_swiggy_orders AS f
ON c.category_id = f.category_id
GROUP BY 1
ORDER BY 2 DESC;

--Most ordered dishes

SELECT d.dish_name, COUNT(f.order_id) AS total_orders
FROM dim_dish AS d
JOIN fact_swiggy_orders AS f
ON d.dish_id = f.dish_id
GROUP BY 1
ORDER BY 2 DESC;

--Cuisine performance → Orders + Avg Rating

SELECT c.category,
	COUNT(f.order_id) AS total_orders,
	ROUND(AVG(f.rating),1) AS avg_rating
FROM dim_category AS c
JOIN fact_swiggy_orders AS f
ON c.category_id = f.category_id
GROUP BY 1
ORDER BY 2 DESC;

--Customer Spending Insights....
--Total Orders by Price_Range

SELECT
	CASE 
		WHEN price < 100 THEN 'Under 100'
		WHEN price BETWEEN 100 AND 199 THEN '100-199'
		WHEN price BETWEEN 200 AND 299 THEN '200-299'
		WHEN price BETWEEN 300 AND 399 THEN '300-399'
		WHEN price BETWEEN 400 AND 499 THEN '400-499'
		ELSE '500+'
	END AS price_range,
	COUNT(order_id) AS total_orders
FROM fact_swiggy_orders
GROUP BY 1
ORDER BY 1 ASC;

--Rating Analysis....
--Rating Count Distribution(1-5)

SELECT
	rating,
	COUNT(*) AS rating_count
FROM fact_swiggy_orders
GROUP BY 1
ORDER BY 2 DESC;



