-- Monday coffee -- data analysis 
create database MondaycoffeeDB;

use MondaycoffeeDB;

Create Table city
(
city_id INT primary key,
city_name varchar(15),
population bigint,
estimated_rent Float,
city_rank INT);

Create table customers
(customer_id INT primary key,
customer_name varchar(25),
city_id INT,
constraint fk_city foreign key (city_id) references city(city_id)
);

Create table products
(product_id INT primary key,
product_name varchar(35), 
price float);

create table sales
(sale_id int primary key,
sale_date date,
product_id INT,
customer_id INT,
total FLoat,
rating INT,
constraint fk_products foreign key(product_id) references products(product_id),
constraint fk_customers foreign key (customer_id) references customers(customer_id)
);

-- Import city

SET GLOBAL local_infile = 1;

select * from city;
select * from products;
select * from customers;
select * from sales;

-- Reports and Data analysis 
-- 1 Coffee Consumers Count

-- How many people in each city are estimated to consume coffee, 
-- given that 25% of the population does?

select 
city_name,
Round((population * 0.25)/100000,2)
city_rank
from city
order by 2 Desc

-- Q.2 Total Revenue from Coffee Sales

-- What is the total revenue generated from coffee sales 
-- across all cities in the last quarter of 2023?

SELECT
    sale_id,
    sale_date,
    YEAR(sale_date) AS year,
    QUARTER(sale_date) AS qtr
FROM sales;

SELECT
    c.city_name,
    SUM(s.total) AS total_revenue
FROM sales AS s
JOIN products AS p
    ON s.product_id = p.product_id
JOIN customers AS cu
    ON s.customer_id = cu.customer_id
JOIN city AS c
    ON cu.city_id = c.city_id
WHERE LOWER(p.product_name) LIKE '%coffee%'
  AND s.sale_date >= '2023-10-01'
  AND s.sale_date < '2024-01-01'
GROUP BY c.city_name
ORDER BY total_revenue DESC;
  
 -- Q.3 — Sales Count for Each Product
 -- How many units of each coffee product have been sold?
 
 select
      p.product_name,
      count(s.sale_id) as total_orders
 from products as p
 left JOIN
 sales as s
 ON s.product_id = p.product_id
 Group by 1
 Order by 2 desc 
 
 -- Q.5 — Averages sales amountper ity
 -- what is the average sales amount per customer in each city ?
 
-- city and total sales
-- number of customer in each city
-- what is average sale amount per customer in each city

SELECT
    ci.city_name,
    SUM(s.total) AS total_revenue,
    COUNT(DISTINCT s.customer_id) AS total_cx,
    Round(
             sum(s.total)/COUNT(DISTINCT s.customer_id),
             2
             ) AS avg_sale_pr_cx
FROM sales AS s
JOIN customers AS c
    ON s.customer_id = c.customer_id
JOIN city AS ci
    ON ci.city_id = c.city_id
GROUP BY 1
ORDER BY 2 DESC;

use mondaycoffeedb;
-- City Population and Coffee Consumers
-- Provide a list of cities along with their 
-- populations and estimated coffee consumers.

with city_table as 
(
select 
     city_name,
     Round(population *0.25/1000000, 2) as coffee_consumers
From city
),
customers_table
AS
(
select 
     ci.city_name,
     count(distinct c.customer_id) as unique_cx
from sales as s
Join customers as c
ON c.customer_id = s.customer_id
JOIN city as ci
ON ci.city_id = c.city_id
Group by 1
)

SHOW TABLES;

SELECT
    c.city_name,
    c.coffee_consumers AS coffee_consumer_in_millions,
    cu.unique_cx
FROM city AS c
JOIN customers AS cu
    ON c.city_name = cu.city_name
LIMIT 0, 1000;
      
-- Top Selling Products by City
-- What are the top 3 selling products in each city based on sales volume?

SELECT
    ci.city_name,
    p.product_name,
    COUNT(s.sale_id) AS total_orders,
    DENSE_RANK() OVER (
        PARTITION BY ci.city_name
        ORDER BY COUNT(s.sale_id) DESC
    ) AS city_rank
FROM sales AS s
JOIN products AS p
    ON s.product_id = p.product_id
JOIN customers AS c
    ON c.customer_id = s.customer_id
JOIN city AS ci
    ON ci.city_id = c.city_id
GROUP BY 1, 2;
-- order by 1,3 desc

Use mondaycoffeedb;
-- Customer Segmentation by City
-- How many unique customers are there in each city who have purchased coffee products?

select * from products;

SELECT 
     ci.city_name,
     count(distinct c.customer_id) as unique_cx
FROM city AS ci
Left JOIN customers AS c
ON ci.city_id = c.city_id
Join sales as s     
ON s.customer_id = c.customer_id
where 
     s.product_id IN (1,2,3,4,6,7,8,9,10,11,12,13,14)
group by 1

-- Average Sale vs Rent
-- Find each city and their average sale 
-- per customer and avg rent per customer

Select *
FROM city AS ci
Left JOIN customers AS c
ON ci.city_id = c.city_id
Join sales as s     
ON s.customer_id = c.customer_id


USE mondaycoffeedb;

WITH monthly_sale AS (
    SELECT
        ci.city_name,
        EXTRACT(MONTH FROM s.sale_date) AS month,
        EXTRACT(YEAR FROM s.sale_date) AS year,
        SUM(s.total) AS total_sale
    FROM sales AS s
    JOIN customers AS c
        ON c.customer_id = s.customer_id
    JOIN city AS ci
        ON ci.city_id = c.city_id
    GROUP BY ci.city_name, year, month
),
growth_ratio AS (
    SELECT
        city_name,
        month,
        year,
        total_sale AS cr_month_sale,
        LAG(total_sale, 1) OVER (
            PARTITION BY city_name
            ORDER BY year, month
        ) AS last_month_sale
    FROM monthly_sale
)
SELECT
    city_name,
    month,
    year,
    cr_month_sale,
    last_month_sale,
    ROUND(cr_month_sale - last_month_sale, 2) AS mom_diff
FROM growth_ratio
where
     last_month_sale IS NOT NULL;
	
WITH city_table AS (
    SELECT 
        ci.city_name,
        SUM(s.total) AS total_revenue,
        COUNT(DISTINCT s.customer_id) AS total_cx,
        ROUND(
            SUM(s.total) / COUNT(DISTINCT s.customer_id), 
            2
        ) AS avg_sale_pr_cx
    FROM sales AS s
    JOIN customers AS c
        ON s.customer_id = c.customer_id
    JOIN city AS ci
        ON ci.city_id = c.city_id
    GROUP BY 1
    ORDER BY 2 DESC
),
city_rent AS (
    SELECT 
        city_name, 
        estimated_rent,
        ROUND((population * 0.25) / 1000000, 3) AS estimated_coffee_consumer_in_millions
    FROM city
)
SELECT 
    cr.city_name,
    ct.total_revenue,
    cr.estimated_rent AS total_rent,
    ct.total_cx,
    cr.estimated_coffee_consumer_in_millions,
    ct.avg_sale_pr_cx,
    ROUND(
        cr.estimated_rent / ct.total_cx, 
        2
    ) AS avg_rent_per_cx
FROM city_rent AS cr
JOIN city_table AS ct
    ON cr.city_name = ct.city_name
ORDER BY 2 DESC;

-- Recomendation
-- City 1: Pune
	1.Average rent per customer is very low.
	2.Highest total revenue.
	3.Average sales per customer is also high.

City 2: Delhi
	1.Highest estimated coffee consumers at 7.7 million.
	2.Highest total number of customers, which is 68.
	3.Average rent per customer is 330 (still under 500).

City 3: Jaipur
	1.Highest number of customers, which is 69.
	2.Average rent per customer is very low at 156.
	3.Average sales per customer is better at 11.6k.









