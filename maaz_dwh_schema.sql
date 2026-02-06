-- ==========================================================
--  WALMART DATA WAREHOUSE – STAR SCHEMA (WITH TIME DIMENSION)
--  FACT: Fact_Sales
--  DIMENSIONS: Dim_Customer, Dim_Product, Dim_Time
-- ==========================================================

-- =========================
-- 0. CREATE DATABASE
-- =========================
DROP DATABASE IF EXISTS walmart_dwh;
CREATE DATABASE walmart_dwh;
USE walmart_dwh;

-- =========================
-- 1. DROP OLD TABLES (Safety)
-- =========================
DROP TABLE IF EXISTS Fact_Sales;
DROP TABLE IF EXISTS Dim_Time;
DROP TABLE IF EXISTS Dim_Product;
DROP TABLE IF EXISTS Dim_Customer;

-- =========================
-- 2. CREATE DIMENSIONS
-- =========================

-- ----------------------------------------
-- DIMENSION 1 — CUSTOMER
-- ----------------------------------------
CREATE TABLE Dim_Customer (
    Customer_ID INT PRIMARY KEY,
    Gender VARCHAR(10),
    Age VARCHAR(20),
    Occupation INT,
    City_Category CHAR(1),
    Stay_In_Current_City_Years VARCHAR(10),
    Marital_Status TINYINT
);

-- ----------------------------------------
-- DIMENSION 2 — PRODUCT
-- ----------------------------------------
CREATE TABLE Dim_Product (
    Product_ID VARCHAR(50) PRIMARY KEY,
    Product_Category VARCHAR(100),
    Price DECIMAL(10,2),
    StoreID INT,
    SupplierID INT,
    StoreName VARCHAR(100),
    SupplierName VARCHAR(100)
);

-- ----------------------------------------
-- DIMENSION 3 — TIME
-- ----------------------------------------
CREATE TABLE Dim_Time (
    Time_ID INT AUTO_INCREMENT PRIMARY KEY,
    Full_Date DATE UNIQUE,
    Day INT,
    Month INT,
    Year INT,
    Quarter INT,
    Weekday_Name VARCHAR(15),
    IsWeekend TINYINT,
    Season VARCHAR(20)
);

-- =========================
-- 3. CREATE FACT TABLE
-- =========================

CREATE TABLE Fact_Sales (
    Fact_ID BIGINT AUTO_INCREMENT PRIMARY KEY,

    -- Foreign Keys
    Customer_ID INT,
    Product_ID VARCHAR(50),
    Time_ID INT,      -- FIXED from DATE to INT ✔

    -- Transaction Details
    OrderID VARCHAR(50),
    Quantity INT,

    -- Measures
    UnitPriceAtSale DECIMAL(10,2),
    TotalAmount DECIMAL(12,2),
    DiscountAmount DECIMAL(12,2),
    FinalAmount DECIMAL(12,2),
    ProfitAmount DECIMAL(12,2),
    OrderTypeFlag VARCHAR(10),

    -- Foreign Key Constraints
    CONSTRAINT fk_customer
        FOREIGN KEY (Customer_ID) REFERENCES Dim_Customer(Customer_ID),

    CONSTRAINT fk_product
        FOREIGN KEY (Product_ID) REFERENCES Dim_Product(Product_ID),

    CONSTRAINT fk_time
        FOREIGN KEY (Time_ID) REFERENCES Dim_Time(Time_ID)
);

-- =========================
-- 4. ADD INDEXES
-- =========================

-- -------- DIMENSION TABLES --------

-- Dim_Customer indexes
CREATE INDEX idx_customer_gender ON Dim_Customer(Gender);
CREATE INDEX idx_customer_city ON Dim_Customer(City_Category);

-- Dim_Product indexes
CREATE INDEX idx_product_category ON Dim_Product(Product_Category);
CREATE INDEX idx_product_store ON Dim_Product(StoreID);

-- Dim_Time indexes
CREATE INDEX idx_time_month ON Dim_Time(Month);
CREATE INDEX idx_time_year ON Dim_Time(Year);

-- -------- FACT TABLE INDEXES --------

CREATE INDEX idx_fact_customer ON Fact_Sales(Customer_ID);
CREATE INDEX idx_fact_product ON Fact_Sales(Product_ID);
CREATE INDEX idx_fact_time ON Fact_Sales(Time_ID);

-- Composite indexes for fast OLAP queries
CREATE INDEX idx_fact_customer_time ON Fact_Sales(Customer_ID, Time_ID);
CREATE INDEX idx_fact_product_time ON Fact_Sales(Product_ID, Time_ID);


SELECT COUNT(*) AS total_fact_rows
FROM Fact_Sales;

SELECT COUNT(*) AS total_customers
FROM dim_customer;

SELECT COUNT(*) AS total_products
FROM dim_product;


-- questionI
USE walmart_dwh;
SELECT 
    MONTH(t.Full_Date) AS Month,
    CASE WHEN t.IsWeekend = 1 THEN 'Weekend' ELSE 'Weekday' END AS Day_Type,
    p.Product_ID,
    p.Product_Category,
    SUM(f.TotalAmount) AS Revenue
FROM Fact_Sales f
JOIN Dim_Product p ON f.Product_ID = p.Product_ID
JOIN Dim_Time t ON f.Time_ID = t.Time_ID
WHERE t.Year = 2020
GROUP BY 
    MONTH(t.Full_Date),
    CASE WHEN t.IsWeekend = 1 THEN 'Weekend' ELSE 'Weekday' END,
    p.Product_ID,
    p.Product_Category
ORDER BY Month, Day_Type, Revenue DESC
LIMIT 5;


-- question 2

SELECT 
    c.Gender,
    c.Age,
    c.City_Category,
    SUM(f.TotalAmount) AS Total_Purchase
FROM Fact_Sales f
JOIN Dim_Customer c ON f.Customer_ID = c.Customer_ID
GROUP BY c.Gender, c.Age, c.City_Category
ORDER BY Total_Purchase DESC;


-- question 3
SELECT 
    c.Occupation,
    p.Product_Category,
    SUM(f.TotalAmount) AS Total_Sales
FROM Fact_Sales f
JOIN Dim_Customer c ON f.Customer_ID = c.Customer_ID
JOIN Dim_Product p ON f.Product_ID = p.Product_ID
GROUP BY c.Occupation, p.Product_Category
ORDER BY c.Occupation, Total_Sales DESC;

-- question4
SELECT 
    c.Gender,
    c.Age,
    t.Quarter,
    SUM(f.TotalAmount) AS Total_Purchase
FROM Fact_Sales f
JOIN Dim_Customer c ON f.Customer_ID = c.Customer_ID
JOIN Dim_Time t ON f.Time_ID = t.Time_ID
WHERE t.Year = 2020
GROUP BY c.Gender, c.Age, t.Quarter
ORDER BY c.Gender, c.Age, t.Quarter;


-- question 5
SELECT p.Product_Category, c.Occupation, SUM(f.TotalAmount) AS Revenue
FROM Fact_Sales f
JOIN Dim_Customer c ON f.Customer_ID = c.Customer_ID
JOIN Dim_Product p ON f.Product_ID = p.Product_ID
GROUP BY p.Product_Category, c.Occupation
ORDER BY p.Product_Category, Revenue DESC
LIMIT 5;


-- question 6
-- Check if there is data in the past 6 months
SELECT MIN(Full_Date), MAX(Full_Date) FROM Dim_Time;

-- Check number of Fact_Sales linked to those dates
SELECT COUNT(*) 
FROM Fact_Sales f
JOIN Dim_Time t ON f.Time_ID = t.Time_ID
WHERE t.Full_Date >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH);

-- Check how many customers have Marital_Status
SELECT COUNT(*) FROM Dim_Customer WHERE Marital_Status IS NOT NULL;

-- q6
SELECT 
    t.Month,
    c.City_Category,
    c.Marital_Status,
    SUM(f.TotalAmount) AS Revenue
FROM Fact_Sales f
JOIN Dim_Customer c ON f.Customer_ID = c.Customer_ID
JOIN Dim_Time t ON f.Time_ID = t.Time_ID
WHERE t.Full_Date >= '2020-07-01'  -- last 6 months of 2020
GROUP BY t.Month, c.City_Category, c.Marital_Status
ORDER BY t.Month, c.City_Category, Revenue DESC;


-- Total revenue from all sales
SELECT SUM(TotalAmount) AS Total_Revenue
FROM Fact_Sales;

-- q7
SELECT c.Stay_In_Current_City_Years, c.Gender, AVG(f.TotalAmount) AS Avg_Purchase
FROM Fact_Sales f
JOIN Dim_Customer c ON f.Customer_ID = c.Customer_ID
GROUP BY c.Stay_In_Current_City_Years, c.Gender
ORDER BY c.Stay_In_Current_City_Years, c.Gender;

-- q8
SELECT c.City_Category, p.Product_Category, SUM(f.TotalAmount) AS Revenue
FROM Fact_Sales f
JOIN Dim_Customer c ON f.Customer_ID = c.Customer_ID
JOIN Dim_Product p ON f.Product_ID = p.Product_ID
GROUP BY c.City_Category, p.Product_Category
ORDER BY p.Product_Category, Revenue DESC
LIMIT 5;

-- q9
SELECT 
    t.Month,
    p.Product_Category,
    SUM(f.TotalAmount) AS Monthly_Revenue,
    (SUM(f.TotalAmount) - LAG(SUM(f.TotalAmount)) OVER (PARTITION BY p.Product_Category ORDER BY t.Month)) / 
    LAG(SUM(f.TotalAmount)) OVER (PARTITION BY p.Product_Category ORDER BY t.Month) * 100 AS MoM_Growth
FROM Fact_Sales f
JOIN Dim_Product p ON f.Product_ID = p.Product_ID
JOIN Dim_Time t ON f.Time_ID = t.Time_ID
WHERE t.Year = 2020
GROUP BY t.Month, p.Product_Category
ORDER BY p.Product_Category, t.Month;


-- QI0:
SELECT c.Age, 
       CASE WHEN t.IsWeekend = 1 THEN 'Weekend' ELSE 'Weekday' END AS Day_Type,
       SUM(f.TotalAmount) AS Revenue
FROM Fact_Sales f
JOIN Dim_Customer c ON f.Customer_ID = c.Customer_ID
JOIN Dim_Time t ON f.Time_ID = t.Time_ID
WHERE t.Year = 2020
GROUP BY c.Age, Day_Type
ORDER BY c.Age, Day_Type;

-- QII:
WITH revenue_data AS (
    SELECT
        MONTH(t.Full_Date) AS Month,
        CASE WHEN t.IsWeekend = 1 THEN 'Weekend' ELSE 'Weekday' END AS Day_Type,
        p.Product_ID,
        p.Product_Category,
        SUM(f.TotalAmount) AS Revenue
    FROM Fact_Sales f
    JOIN Dim_Product p ON f.Product_ID = p.Product_ID
    JOIN Dim_Time t ON f.Time_ID = t.Time_ID
    WHERE t.Year = 2020
    GROUP BY
        MONTH(t.Full_Date),
        Day_Type,
        p.Product_ID,
        p.Product_Category
),
ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY Month, Day_Type
            ORDER BY Revenue DESC
        ) AS rn
    FROM revenue_data
)
SELECT
    Month,
    Day_Type,
    Product_ID,
    Product_Category,
    Revenue
FROM ranked
WHERE rn <= 5
ORDER BY Month, Day_Type, Revenue DESC;



-- QI2:
SELECT StoreID, Quarter, 
       SUM(TotalAmount) AS Revenue,
       (SUM(TotalAmount) - LAG(SUM(TotalAmount)) OVER (PARTITION BY StoreID ORDER BY Quarter)) /
       LAG(SUM(TotalAmount)) OVER (PARTITION BY StoreID ORDER BY Quarter) * 100 AS Growth_Rate
FROM Fact_Sales f
JOIN Dim_Product p ON f.Product_ID = p.Product_ID
JOIN Dim_Time t ON f.Time_ID = t.Time_ID
WHERE t.Year = 2017
GROUP BY StoreID, Quarter
ORDER BY StoreID, Quarter;


-- QI3:
SELECT p.StoreName, p.SupplierName, p.Product_Category, SUM(f.TotalAmount) AS Revenue
FROM Fact_Sales f
JOIN Dim_Product p ON f.Product_ID = p.Product_ID
GROUP BY p.StoreName, p.SupplierName, p.Product_Category
ORDER BY p.StoreName, p.SupplierName, Revenue DESC;

-- QI4:
SELECT p.Product_Category, t.Season, SUM(f.TotalAmount) AS Revenue
FROM Fact_Sales f
JOIN Dim_Product p ON f.Product_ID = p.Product_ID
JOIN Dim_Time t ON f.Time_ID = t.Time_ID
GROUP BY p.Product_Category, t.Season
ORDER BY p.Product_Category, t.Season;

-- QI5:
USE walmart_dw;

SELECT p.StoreName, p.SupplierName, t.Month,
       SUM(f.TotalAmount) AS Revenue,
       (SUM(f.TotalAmount) - LAG(SUM(f.TotalAmount)) OVER (PARTITION BY p.StoreName, p.SupplierName ORDER BY t.Month)) / 
       LAG(SUM(f.TotalAmount)) OVER (PARTITION BY p.StoreName, p.SupplierName ORDER BY t.Month) * 100 AS Volatility
FROM Fact_Sales f
JOIN Dim_Product p ON f.Product_ID = p.Product_ID
JOIN Dim_Time t ON f.Time_ID = t.Time_ID
GROUP BY p.StoreName, p.SupplierName, t.Month
ORDER BY p.StoreName, p.SupplierName, t.Month;

-- QI6:
SELECT 
    f1.Product_ID AS Product_A,
    f2.Product_ID AS Product_B,
    COUNT(*) AS Together_Count
FROM Fact_Sales f1
JOIN Fact_Sales f2
    ON f1.OrderID = f2.OrderID
   AND f1.Product_ID < f2.Product_ID
WHERE f1.OrderID IS NOT NULL
GROUP BY f1.Product_ID, f2.Product_ID
ORDER BY Together_Count DESC
LIMIT 5;





-- QI7:
SELECT 
    p.StoreName, 
    p.SupplierName, 
    p.Product_Category, 
    SUM(f.TotalAmount) AS Revenue
FROM Fact_Sales f
JOIN Dim_Product p ON f.Product_ID = p.Product_ID
JOIN Dim_Time t ON f.Time_ID = t.Time_ID
WHERE t.Year = 2020
GROUP BY p.StoreName, p.SupplierName, p.Product_Category WITH ROLLUP;



-- QI8:
SELECT p.Product_Category,
       SUM(CASE WHEN t.Month <= 6 THEN f.TotalAmount ELSE 0 END) AS H1_Revenue,
       SUM(CASE WHEN t.Month > 6 THEN f.TotalAmount ELSE 0 END) AS H2_Revenue,
       SUM(f.TotalAmount) AS Yearly_Revenue,
       SUM(CASE WHEN t.Month <= 6 THEN f.Quantity ELSE 0 END) AS H1_Qty,
       SUM(CASE WHEN t.Month > 6 THEN f.Quantity ELSE 0 END) AS H2_Qty,
       SUM(f.Quantity) AS Yearly_Qty
FROM Fact_Sales f
JOIN Dim_Product p ON f.Product_ID = p.Product_ID
JOIN Dim_Time t ON f.Time_ID = t.Time_ID
WHERE t.Year = 2020
GROUP BY p.Product_Category
ORDER BY p.Product_Category;

-- QI9:
SELECT f.Product_ID, t.Full_Date, SUM(f.TotalAmount) AS Daily_Revenue,
       AVG(SUM(f.TotalAmount)) OVER (PARTITION BY f.Product_ID) AS Avg_Revenue,
       CASE WHEN SUM(f.TotalAmount) > 2 * AVG(SUM(f.TotalAmount)) OVER (PARTITION BY f.Product_ID)
            THEN 'Spike' ELSE 'Normal' END AS Status
FROM Fact_Sales f
JOIN Dim_Time t ON f.Time_ID = t.Time_ID
GROUP BY f.Product_ID, t.Full_Date
ORDER BY f.Product_ID, t.Full_Date;

-- Q20:

SELECT 
    IFNULL(p.StoreName, 'Unknown Store') AS StoreName,
    t.Year,
    t.Quarter,
    SUM(f.TotalAmount) AS TotalRevenue
FROM Fact_Sales f
JOIN Dim_Product p ON f.Product_ID = p.Product_ID
JOIN Dim_Time t ON f.Time_ID = t.Time_ID
GROUP BY StoreName, t.Year, t.Quarter
ORDER BY StoreName, t.Year, t.Quarter;

SELECT 
    COUNT(*) AS Null_StoreNames 
FROM Dim_Product 
WHERE StoreName IS NULL;

SELECT 
    COUNT(*) AS Null_SupplierNames 
FROM Dim_Product 
WHERE SupplierName IS NULL;

SELECT 
    COUNT(*) AS Null_StoreNames 
FROM Dim_Product 
WHERE StoreName IS NULL;

SELECT 
    COUNT(*) AS Null_SupplierNames 
FROM Dim_Product 
WHERE SupplierName IS NULL;

SELECT * FROM Dim_Product LIMIT 10;



