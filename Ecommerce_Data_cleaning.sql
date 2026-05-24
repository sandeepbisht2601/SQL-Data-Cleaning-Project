                                  -- SECTION 1 : DATABASE & TABLE SETUP 

CREATE DATABASE IF NOT EXISTS ecommerce_project;
USE ecommerce_project;

-- Raw staging table  (all columns as TEXT so dirty data imports without errors) ---------------

CREATE TABLE orders_raw (
    order_id          TEXT,
    customer_id       TEXT,
    customer_name     TEXT,
    email             TEXT,
    phone_number      TEXT,
    gender            TEXT,
    age               TEXT,
    city              TEXT,
    state             TEXT,
    country           TEXT,
    product_name      TEXT,
    category          TEXT,
    quantity          TEXT,
    unit_price        TEXT,
    discount_percent  TEXT,
    total_amount      TEXT,
    payment_method    TEXT,
    order_status      TEXT,
    order_date        TEXT,
    ship_date         TEXT
);


                                       -- SECTION 2 : LOAD CSV DATA 

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/ecommerce_orders_raw.csv'
INTO TABLE orders_raw
FIELDS TERMINATED BY ','                                                                        -- Columns separated by comma --
ENCLOSED BY '"'                            														-- Text inside quotes --
LINES TERMINATED BY '\n'																		-- New row after Enter -- 
IGNORE 1 ROWS;																					-- Skip header row -- 


-- Verify import

SELECT COUNT(*) AS total_rows FROM orders_raw;               -- 1220 --

                                        -- SECTION 3 : DATA EXPLORATION  (understand the mess before cleaning)

-- 3.1  Spot NULL / blank values per column

SELECT 
	SUM(order_id      IS NULL OR order_id      = '') AS order_id_missing,
    SUM(customer_id   IS NULL OR customer_id   = '') AS customer_id_missing,
    SUM(customer_name IS NULL OR customer_name = '') AS name_missing,
    SUM(email         IS NULL OR email         = '') AS email_missing,
    SUM(phone_number  IS NULL OR phone_number  = '') AS phone_missing,
    SUM(gender        IS NULL OR gender        = '') AS gender_missing,
    SUM(age           IS NULL OR age           = '') AS age_missing,
    SUM(city          IS NULL OR city          = '') AS city_missing,
    SUM(state         IS NULL OR state         = '') AS state_missing,
    SUM(country       IS NULL OR country       = '') AS country_missing,
    SUM(product_name  IS NULL OR product_name  = '') AS product_missing,
    SUM(category      IS NULL OR category      = '') AS category_missing,
    SUM(quantity      IS NULL OR quantity      = '') AS quantity_missing,
    SUM(unit_price    IS NULL OR unit_price    = '') AS price_missing,
    SUM(discount_percent IS NULL OR discount_percent = '') AS discount_missing,
    SUM(total_amount  IS NULL OR total_amount  = '') AS amount_missing,
    SUM(payment_method IS NULL OR payment_method = '') AS payment_method_missing,
    SUM(order_status  IS NULL OR order_status  = '') AS status_missing,
    SUM(order_date    IS NULL OR order_date    = '') AS order_date_missing,
    SUM(ship_date     IS NULL OR ship_date     = '') AS ship_date_missing,
    SUM(rating        IS NULL OR rating        = '') AS rating_missing
FROM orders_raw
;
    
-- 3.2  Find fully duplicate rows


SELECT order_id, customer_id, customer_name, product_name, 
       quantity, total_amount, order_date, COUNT(*)
FROM orders_raw
GROUP BY order_id, customer_id, customer_name, product_name, 
       quantity, total_amount, order_date
HAVING COUNT(*) > 1
;

-- 3.3  Find duplicate order_id 

select order_id, COUNT(*)
FROM orders_raw
GROUP BY order_id
HAVING COUNT(*) > 1
;


-- 3.4  Check inconsistent category values

SELECT TRIM(category) AS category ,
	   COUNT(*)       AS count
FROM orders_raw
GROUP BY TRIM(category)
;
	

-- 3.5  Check inconsistent order_status values

SELECT TRIM(order_status) AS status ,
	   COUNT(*)       AS count
FROM orders_raw
GROUP BY TRIM(order_status)
;

-- 3.6  Check gender values
SELECT TRIM(gender) AS category ,
	   COUNT(*)       AS count
FROM orders_raw
GROUP BY TRIM(gender)
;

-- 3.7  Find currency symbols in price columns

SELECT unit_price , total_amount
FROM orders_raw
WHERE  unit_price LIKE '%₹%'
	OR unit_price LIKE '%$%'
    OR total_amount LIKE '%₹%'
    OR total_amount LIKE '%$%'
LIMIT 20
;

-- 3.8  Find % sign in discount column

SELECT discount_percent
FROM orders_raw
WHERE discount_percent LIKE '%\\%%'
;

-- 3.9 Find invalid / suspicious emails

SELECT email
FROM orders_raw
WHERE email NOT LIKE '%@%.%'
OR    email = ''
OR    email IS NULL
;

-- 3.10 Find negative quantities and prices

SELECT order_id, quantity, unit_price, total_amount
FROM orders_raw
WHERE CAST(quantity AS SIGNED) < 0 
OR    CAST(REPLACE(REPLACE(unit_price,'₹',''),'$','') AS DECIMAL(10,2)) < 0
OR    CAST(REPLACE(REPLACE(total_amount,'₹',''),'$','') AS DECIMAL(10,2)) < 0
OR    unit_price REGEXP '₹|\\$'
OR    total_amount REGEXP '₹|\\$'
;
   
-- 3.11 Sample of mixed date formats

SELECT order_date, ship_date
FROM orders_raw
LIMIT 30;


                                                    -- SECTION 4 : DATA CLEANING

-- STEP 4.0  Create the clean table with proper data types 

CREATE TABLE order_clean ( 
        order_id 				VARCHAR(20),
        customer_id				VARCHAR(20),
        customer_name 			VARCHAR(50),
        email 					VARCHAR(100),
        phone_number			VARCHAR(20),
        gender					VARCHAR(10),
        age						INT,
        city					VARCHAR(50),
        state					VARCHAR(50),
        country					VARCHAR(50),
        product_name			VARCHAR(100),
        category				VARCHAR(50),
        quantity				INT,
        unit_price				DECIMAL(10,2),
        discount_percent   		DECIMAL(5,2),
        total_amount			DECIMAL(10,2),
        payment_method			VARCHAR(50),
        order_status			VARCHAR(50),
        order_date				DATE,
        ship_date				DATE,
        rating					DECIMAL(3,1)
);


-- 4.1  Remove exact duplicate rows  & create temporary table 



CREATE TEMPORARY TABLE temp_clean AS 
SELECT * 
FROM (
		SELECT *,
			   ROW_NUMBER() OVER(PARTITION BY order_id
								 ORDER BY order_id
	                             ) AS rn
		FROM orders_raw 
	  ) ranked
WHERE rn = 1 
;



SELECT COUNT(*) AS rows_after_removing_dup FROM temp_clean;                                     -- 1180 --
        
-- 4.2  Fix text cleaning (trim spaces)

UPDATE temp_clean
SET 
	customer_name = TRIM(customer_name),
	city          = TRIM(city),
    state		  = TRIM(state),
    country		  = TRIM(country),
    product_name  = TRIM(product_name)
;

-- 4.3  Standardise GENDER

UPDATE temp_clean
SET gender = CASE
			WHEN UPPER(TRIM(gender)) IN ('MALE','M') THEN 'Male' 
            WHEN UPPER(TRIM(gender)) IN ('FEMALE','F') THEN 'Female'
            ELSE NULL 
            END
;

-- 4.4  Standardise CATEGORY

UPDATE temp_clean
SET category = CASE
			WHEN UPPER(TRIM(category)) IN ('BEAUTTY','BEAUTY','BEUTY') 
            THEN 'Beauty'
			WHEN UPPER(TRIM(category)) IN ('BOOK','BOOKS','BOOKSS') 
            THEN 'Books'
            WHEN UPPER(TRIM(category)) IN ('CLOTHING','CLOTHINGS','CLOTHNG','CLOTING') 
            THEN 'Clothing'
            WHEN UPPER(TRIM(category)) IN ('ELECTORNICS','ELECTRONCIS','ELECTRONIC','ELECTRONICS') 
            THEN 'Electronics'
            WHEN UPPER(TRIM(category)) IN ('GROCERIES','GROCERY','GROCEY') 
            THEN 'Grocery'
            WHEN UPPER(TRIM(category)) IN ('HOM & KITCHEN','HOME AND KITCHEN','HOME&KITCHEN','HOME & KITCHEN') 
            THEN 'Home & Kitchen'
            WHEN UPPER(TRIM(category)) IN ('SPORT','SPORTS','SPROTS') 
            THEN 'Sports'
            WHEN UPPER(TRIM(category)) IN ('TOOYS','TOY','TOYS') 
            THEN 'Toys'
            ELSE TRIM(category)
            END
;
       
-- 4.5  Standardise ORDER_STATUS 
UPDATE temp_clean
SET order_status = CASE
    WHEN UPPER(TRIM(order_status)) IN ('DELIVERED','DELIVERD','DLVRD')
         THEN 'Delivered'
    WHEN UPPER(TRIM(order_status)) IN ('SHIPPED','SHIPED','SHIPPD')
         THEN 'Shipped'
    WHEN UPPER(TRIM(order_status)) IN ('PROCESSING','PROCESING','IN PROCESS')
         THEN 'Processing'
    WHEN UPPER(TRIM(order_status)) IN ('CANCELLED','CANCELED','CANCELD')
         THEN 'Cancelled'
    WHEN UPPER(TRIM(order_status)) IN ('RETURNED','RETURND','RETURN')
         THEN 'Returned'
    WHEN UPPER(TRIM(order_status)) IN ('PENDING','PENDNG','PNDNG')
         THEN 'Pending'
    ELSE TRIM(order_status)
END;
     
-- STEP 4.6  Standardise PAYMENT_METHOD  

UPDATE temp_clean
SET payment_method = CASE
		WHEN UPPER(REPLACE(TRIM(payment_method),'_',' ')) = 'CREDIT CARD' THEN 'Credit card'
        WHEN UPPER(REPLACE(TRIM(payment_method),'_',' ')) = 'DEBIT CARD' THEN 'Debit card'
        WHEN UPPER(REPLACE(TRIM(payment_method),'_',' ')) = 'NET BANKING' THEN 'Net Banking'
        WHEN UPPER(REPLACE(TRIM(payment_method),'_',' ')) = 'CASH ON DELIVERY' THEN 'Cash on Delivery'
        WHEN UPPER(REPLACE(TRIM(payment_method),'_',' ')) = 'WALLET' THEN 'Wallet'
        WHEN UPPER(REPLACE(TRIM(payment_method),'_',' ')) = 'UPI' THEN 'UPI'
		ELSE TRIM(payment_method)
END
;
     
-- STEP 4.7  Remove currency symbols & % signs, convert to numbers 

UPDATE temp_clean
SET 
	unit_price       	    = REPLACE(REPLACE(unit_price,'₹',''),'$',''),
    total_amount      		= REPLACE(REPLACE(total_amount,'₹',''),'$',''),
    discount_percent        = REPLACE(discount_percent,'%','')
;

-- STEP 4.8  Handle empty strings → set to NULL

UPDATE temp_clean
SET 
    customer_name    = NULLIF(TRIM(customer_name), ''),
    email            = NULLIF(TRIM(email), ''),
    phone_number     = NULLIF(TRIM(phone_number), ''),
    city             = NULLIF(TRIM(city), ''),
    state            = NULLIF(TRIM(state), ''),
    product_name     = NULLIF(TRIM(product_name), ''),
    age              = NULLIF(TRIM(age), ''),
    unit_price       = NULLIF(TRIM(unit_price), ''),
    total_amount     = NULLIF(TRIM(total_amount), ''),
    discount_percent = NULLIF(TRIM(discount_percent), '')
;

-- STEP 4.9  Mark invalid emails as NULL

UPDATE temp_clean
SET email = NULL
WHERE email IS NOT NULL
	  AND (email='invalidemail' 
	  OR email NOT LIKE '%@%' 
	  OR email NOT LIKE '%.%')
;
  
-- STEP 4.10 Fix negative quantities → set to NULL

UPDATE temp_clean
SET quantity = NULL
WHERE quantity IS NOT NULL
  AND quantity REGEXP '^-';

UPDATE temp_clean
SET unit_price = NULL
WHERE unit_price IS NOT NULL
  AND unit_price REGEXP '^-';
  


-- 4.11 Parse & standardise dates using STR_TO_DATE

ALTER TABLE temp_clean
    ADD COLUMN order_date_clean DATE,
    ADD COLUMN ship_date_clean  DATE;
    
    
    
-- ALL 5 formats for order_date -- 

UPDATE temp_clean
SET order_date_clean = CASE 
		WHEN order_date REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN STR_TO_DATE(order_date,'%Y-%m-%d')
	    WHEN order_date REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$' THEN STR_TO_DATE(order_date,'%d/%m/%Y')
        WHEN order_date REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4}$' THEN STR_TO_DATE(order_date,'%m-%d-%Y')
        WHEN order_date REGEXP '^[0-9]{2}-[A-Za-z]{3}-[0-9]{4}$' THEN STR_TO_DATE(order_date,'%d-%b-%Y')
        WHEN order_date REGEXP '^[0-9]{1,2} [A-Za-z]+ [0-9]{4}$' THEN STR_TO_DATE(order_date,'%d %M %Y')
		ELSE NULL 
        END 
;

-- ALL 5 formats for ship_date --

UPDATE temp_clean
SET ship_date_clean = CASE 
		WHEN ship_date REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN STR_TO_DATE(ship_date,'%Y-%m-%d')
	    WHEN ship_date REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$' THEN STR_TO_DATE(ship_date,'%d/%m/%Y')
        WHEN ship_date REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4}$' THEN STR_TO_DATE(ship_date,'%m-%d-%Y')
        WHEN ship_date REGEXP '^[0-9]{2}-[A-Za-z]{3}-[0-9]{4}$' THEN STR_TO_DATE(ship_date,'%d-%b-%Y')
        WHEN ship_date REGEXP '^[0-9]{1,2} [A-Za-z]+ [0-9]{4}$' THEN STR_TO_DATE(ship_date,'%d %M %Y')
		ELSE NULL 
        END 
;

-- 4.12 Flag future order dates as NULL (invalid for historical orders) ─

UPDATE temp_clean
SET order_date_clean = NULL
WHERE order_date_clean > CURDATE()
;

-- 4.13 ship_date must not be before order_date

UPDATE temp_clean
SET ship_date_clean = NULL
WHERE ship_date_clean IS NOT NULL
  AND order_date_clean IS NOT NULL
  AND ship_date_clean < order_date_clean
;
  
  
-- 4.14 Insert clean data into final table 

INSERT INTO orders_clean 
				(order_id, customer_id, customer_name, email, phone_number, gender,
				age, city, state, country, product_name, category, quantity,
				unit_price, discount_percent, total_amount, payment_method,
				order_status, order_date, ship_date)
SELECT 
		TRIM(order_id),
        TRIM(customer_id),
        customer_name,
        email,
        phone_number,
        gender,
        CAST(age  AS UNSIGNED),
        city,
        state,
        country,
        product_name,
        category,
        CAST(quantity AS UNSIGNED),
        CAST(unit_price AS DECIMAL(10,2)),
        CAST(discount_percent AS DECIMAL(5,2)),
        CAST(total_amount AS DECIMAL(10,2)),
        payment_method,
        order_status,
        order_date_clean,
        ship_date_clean
FROM temp_clean
WHERE TRIM(order_id) IS NOT NULL
	  AND TRIM(order_id) <> ''
      ;
        

-- Drop the temp table

DROP TEMPORARY TABLE IF EXISTS temp_clean;


-- STEP 4.15 Quick validation on clean table ────────────────────────────────
-- Null summary on clean table
SELECT
    SUM(order_id       IS NULL) AS null_order_id,
    SUM(customer_name  IS NULL) AS null_name,
    SUM(email          IS NULL) AS null_email,
    SUM(city           IS NULL) AS null_city,
    SUM(age            IS NULL) AS null_age,
    SUM(quantity       IS NULL) AS null_qty,
    SUM(unit_price     IS NULL) AS null_price,
    SUM(order_date     IS NULL) AS null_date
    
FROM orders_clean;

-- Any negative values ?
SELECT COUNT(*) AS negative_qty   FROM orders_clean WHERE quantity    < 0;
SELECT COUNT(*) AS negative_price FROM orders_clean WHERE unit_price  < 0;

-- All categories standardised?
SELECT category, COUNT(*) FROM orders_clean GROUP BY category;

-- All statuses standardised?
SELECT order_status, COUNT(*) FROM orders_clean GROUP BY order_status;

-- Date range check
SELECT MIN(order_date) AS earliest, MAX(order_date) AS latest FROM orders_clean;

-------------------------------------------------
-- END OF PROJECT ----
-------------------------------------------------

-- ISSUES CLEANED

--    Exact duplicate rows removed
--    Currency symbols (₹ $) stripped from price columns
--    Percentage signs stripped from discount column
--    Empty strings converted to NULL
--    Invalid emails set to NULL
--    Negative quantities / prices set to NULL
--    Future order dates set to NULL
--    Mixed date formats standardised to DATE type
--    Gender standardised (M / MALE / male → Male)
--    Category standardised (typos / case variants fixed)
--    Order status standardised
--    Payment method standardised
--    Leading / trailing whitespace removed from text fields




