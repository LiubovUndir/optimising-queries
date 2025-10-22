DROP DATABASE IF EXISTS HW2;
CREATE DATABASE HW2;
USE HW2;


CREATE TABLE Customers (
customer_id INT AUTO_INCREMENT PRIMARY KEY,
first_name VARCHAR(100) NOT NULL,
last_name VARCHAR(200) NOT NULL,
phone_number VARCHAR (12),
email_adress VARCHAR(50));

CREATE TABLE Orders (
order_id INT AUTO_INCREMENT PRIMARY KEY,
customer_id INT NOT NULL,
order_date DATE NOT NULL,
order_status ENUM('in_progress', 'completed') NOT NULL DEFAULT 'in_progress',
payment_status ENUM('completed', 'not_completed') NOT NULL,
payment_date DATE ,
delivery_adress VARCHAR(500),
sending_date DATE
);

CREATE TABLE Managers (
manager_id INT AUTO_INCREMENT PRIMARY KEY,
order_id INT,
salary INT UNSIGNED NULL,
supervisor VARCHAR(100));
SELECT * FROM orders
LIMIT 10;
SELECT * FROM customers
LIMIT 10;
SELECT * FROM managers
LIMIT 10;

-- Very non-optimized query
EXPLAIN ANALYZE
 SELECT 
    o.order_id,
    o.order_date,
    o.order_status,
    o.payment_status,
    c.first_name,
    c.last_name,
    m.supervisor,
    m.salary
FROM Orders o
JOIN Customers c 
    ON o.customer_id = c.customer_id
LEFT JOIN Managers m 
    ON o.order_id = m.order_id
WHERE 
    (
        o.order_status = 'completed'
        OR o.payment_status = 'completed'
        OR o.order_id IN (
            SELECT order_id
            FROM Managers
            WHERE salary > (
                SELECT AVG(salary)
                FROM Managers
            )
        )
          AND o.order_date >= (
        SELECT MIN(order_date)
        FROM (
            SELECT order_date
            FROM Orders
            WHERE order_date IS NOT NULL
            ORDER BY order_date DESC
        ) AS t
        )
    )
  
ORDER BY o.order_date DESC
LIMIT 10;

-- Optimised query 
DROP INDEX idx_managers_salary ON managers; 
 DROP INDEX idx_orders_order_date ON orders;
DROP INDEX idx_orders_status_payment ON Orders;
DROP INDEX idx_orders_customer ON Orders;
DROP INDEX idx_managers_order_salary ON Managers;

CREATE INDEX idx_managers_salary ON managers(salary);-- creating indexes based on our conditions in CTE and main query
CREATE INDEX idx_orders_order_date ON orders(order_date);
CREATE INDEX idx_orders_status_payment ON Orders(order_status, payment_status, order_date);
CREATE INDEX idx_orders_customer ON Orders(customer_id);
CREATE INDEX idx_managers_order_salary ON Managers(order_id, salary);
EXPLAIN    WITH condition_1 AS (  -- creating CTE instead of subquery
 SELECT 
    m.order_id,
    m.salary 
    FROM managers m 
    WHERE m.salary > (
                SELECT AVG(salary)
                FROM Managers) 
)
 SELECT 
    o.order_id,
    o.order_date,
    o.order_status,
    o.payment_status,
    c.first_name,
    c.last_name,
    m.supervisor,
    m.salary
FROM Orders o 
JOIN Customers c 
    ON o.customer_id = c.customer_id
LEFT JOIN Managers m 
    ON o.order_id = m.order_id
LEFT JOIN condition_1 c1 
    ON o.order_id = c1.order_id
WHERE 
    (
        o.order_status = 'completed'
        OR o.payment_status = 'completed'
        OR c1.order_id IS NOT NULL) 
            AND order_date IS NOT NULL -- rewriting query (to simplify condition)
ORDER BY o.order_date DESC
LIMIT 10;

 -- we can see (running explain and explain analyze statements) that optimised query runs a lor faster and takes less resources. WE can also see that in the first query full table scans are implemented, that takes a lor of time whhen we have a lot of data. In the second version index scans are used. 

-- with add index (optimised query)
EXPLAIN analyze WITH condition_1 AS ( 
 SELECT 
    m.order_id,
    m.salary 
    FROM managers m USE INDEX (idx_managers_salary)
    WHERE m.salary > (
                SELECT AVG(salary)
                FROM Managers) 
)
 SELECT 
    o.order_id,
    o.order_date,
    o.order_status,
    o.payment_status,
    c.first_name,
    c.last_name,
    m.supervisor,
    m.salary
FROM Orders o USE INDEX (idx_orders_status_payment)
JOIN Customers c 
    ON o.customer_id = c.customer_id
LEFT JOIN Managers m USE INDEX (idx_managers_order_salary)
    ON o.order_id = m.order_id
LEFT JOIN condition_1 c1 
    ON o.order_id = c1.order_id
WHERE 
    (
        o.order_status = 'completed'
        OR o.payment_status = 'completed'
        OR c1.order_id IS NOT NULL) 
            AND order_date IS NOT NULL
ORDER BY o.order_date DESC
LIMIT 10;


