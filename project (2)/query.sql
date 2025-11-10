-- Drop old tables if they exist
DROP TABLE IF EXISTS Purchases;
DROP TABLE IF EXISTS Products;
DROP TABLE IF EXISTS Customers;
DROP TABLE IF EXISTS Sales;

-- Original sales table
CREATE TABLE Sales (
    customer_id INT,
    age INT,
    gender VARCHAR(10),
    item_purchased VARCHAR(50),
    category VARCHAR(50),
    purchase_amount DECIMAL(10,2),
    location VARCHAR(50),
    size VARCHAR(5),
    color VARCHAR(20),
    season VARCHAR(20),
    review_rating DECIMAL(3,1),
    shipping_type VARCHAR(50),
    payment_method VARCHAR(50)
);

-- Sample check
SELECT * FROM Sales;

-- Normalized tables
CREATE TABLE Customers (
    customer_id SERIAL PRIMARY KEY,
    age INT,
    gender VARCHAR(10),
    location VARCHAR(50)
);

CREATE TABLE Products (
    product_id SERIAL PRIMARY KEY,
    item_name VARCHAR(50),
    category VARCHAR(50),
    size VARCHAR(5),
    color VARCHAR(20)
);

CREATE TABLE Purchases (
    purchase_id SERIAL PRIMARY KEY,
    customer_id INT REFERENCES Customers(customer_id),
    product_id INT REFERENCES Products(product_id),
    purchase_amount DECIMAL(10,2),
    season VARCHAR(20),
    review_rating DECIMAL(3,1),
    shipping_type VARCHAR(50),
    payment_method VARCHAR(50)
);

-- Insert data
-- Customers
INSERT INTO Customers (age, gender, location)
SELECT DISTINCT age, gender, location
FROM Sales;

-- Products
INSERT INTO Products (item_name, category, size, color)
SELECT DISTINCT item_purchased, category, size, color
FROM Sales;

-- Purchases (link customers & products)
INSERT INTO Purchases (customer_id, product_id, purchase_amount, season, review_rating, shipping_type, payment_method)
SELECT 
    c.customer_id,
    p.product_id,
    s.purchase_amount,
    s.season,
    s.review_rating,
    s.shipping_type,
    s.payment_method
FROM Sales s
JOIN Customers c 
  ON s.age = c.age AND s.gender = c.gender AND s.location = c.location
JOIN Products p 
  ON s.item_purchased = p.item_name AND s.category = p.category AND s.size = p.size AND s.color = p.color;

-- Check counts
SELECT
    (SELECT COUNT(*) FROM Sales) AS sales_count,
    (SELECT COUNT(*) FROM Customers) AS customer_count,
    (SELECT COUNT(*) FROM Products) AS product_count,
    (SELECT COUNT(*) FROM Purchases) AS purchase_count;


-- Now run your analytical queries

-- 1. Product categories with highest total sales revenue
SELECT pr.category, SUM(pu.purchase_amount) AS total_sales
FROM Products pr
JOIN Purchases pu ON pr.product_id = pu.product_id
GROUP BY pr.category
ORDER BY total_sales DESC;

-- 2. Average Purchase Amount per Location
SELECT c.location, ROUND(AVG(pu.purchase_amount), 2) AS avg_purchase_amount
FROM Customers c
JOIN Purchases pu ON c.customer_id = pu.customer_id
GROUP BY c.location
ORDER BY avg_purchase_amount DESC;

-- 3. Which age group spends the most?
SELECT 
CASE  WHEN c.age BETWEEN 18 AND 25 THEN '18-25'
 WHEN c.age BETWEEN 26 AND 35 THEN '26-35'
 WHEN c.age BETWEEN 36 AND 50 THEN '36-50'
 ELSE '50+' END AS age_group,
ROUND(AVG(pu.purchase_amount), 2) AS avg_spending
FROM Purchases pu
JOIN Customers c ON pu.customer_id = c.customer_id
GROUP BY age_group
ORDER BY avg_spending DESC;

-- 4. Most preferred product size and color
SELECT pr.size, pr.color, COUNT(*) AS order_count
FROM Purchases pu
JOIN Products pr ON pu.product_id = pr.product_id
GROUP BY pr.size, pr.color
ORDER BY order_count DESC
LIMIT 5;

-- 5. Season with the most shopping
SELECT pu.season, SUM(pu.purchase_amount) AS total_sales
FROM Purchases pu
GROUP BY pu.season
ORDER BY total_sales DESC;

-- 6. Product categories with best review ratings
SELECT pr.category, ROUND(AVG(pu.review_rating), 2) AS avg_rating
FROM Purchases pu
JOIN Products pr ON pu.product_id = pr.product_id
GROUP BY pr.category
ORDER BY avg_rating DESC;

-- 7. Most preferred shipping type
SELECT shipping_type, COUNT(*) AS total_orders
FROM Purchases
GROUP BY shipping_type
ORDER BY total_orders DESC;

-- 8. Most common payment method
SELECT payment_method, COUNT(*) AS usage_count
FROM Purchases
GROUP BY payment_method
ORDER BY usage_count DESC;

-- 9. Average purchase amount by gender
SELECT c.gender, ROUND(AVG(pu.purchase_amount), 2) AS avg_purchase_amount
FROM Customers c
JOIN Purchases pu ON c.customer_id = pu.customer_id
GROUP BY c.gender
ORDER BY avg_purchase_amount DESC;

-- 10. Most purchased color per category
WITH ColorCount AS (
 SELECT pr.category, pr.color,COUNT(*) AS color_count,
  RANK() OVER (PARTITION BY pr.category ORDER BY COUNT(*) DESC) AS rnk
 FROM Purchases pu
JOIN Products pr ON pu.product_id = pr.product_id
 GROUP BY pr.category, pr.color
)
SELECT category, color, color_count
FROM ColorCount
WHERE rnk = 1;
