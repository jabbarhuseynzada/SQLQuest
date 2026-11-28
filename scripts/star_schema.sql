-- Star schema: 3 dimension tables + 1 fact table
-- Source: clean schema (run import_data.sql first)

CREATE SCHEMA IF NOT EXISTS dwh;

-- fact table references dimensions, so drop it first
DROP TABLE IF EXISTS dwh.fact_orders;
DROP TABLE IF EXISTS dwh.dim_customer;
DROP TABLE IF EXISTS dwh.dim_product;
DROP TABLE IF EXISTS dwh.dim_date;


-- dim_customer: who bought

CREATE TABLE dwh.dim_customer AS
SELECT customer_id, first_name, last_name, city, signup_date, email
FROM clean.customers;

ALTER TABLE dwh.dim_customer ADD PRIMARY KEY (customer_id);


-- dim_product: what was bought (P999 is already in clean.products as 'Unknown')

CREATE TABLE dwh.dim_product AS
SELECT product_id, title, category, price
FROM clean.products;

ALTER TABLE dwh.dim_product ADD PRIMARY KEY (product_id);


-- dim_date: when it was bought (one row per day in the orders period)

CREATE TABLE dwh.dim_date AS
SELECT
    to_char(d, 'YYYYMMDD')::int AS date_key,
    d::date AS full_date,
    extract(year FROM d)::int AS year,
    extract(month FROM d)::int AS month,
    to_char(d, 'Month') AS month_name,
    extract(day FROM d)::int AS day,
    to_char(d, 'Day') AS day_name,
    extract(isodow FROM d) IN (6, 7) AS is_weekend
FROM generate_series(
    (SELECT min(order_ts)::date FROM clean.orders),
    (SELECT max(order_ts)::date FROM clean.orders),
    interval '1 day'
) AS d;

ALTER TABLE dwh.dim_date ADD PRIMARY KEY (date_key);


-- fact_orders: one row per order, with numbers to measure

CREATE TABLE dwh.fact_orders AS
SELECT
    order_id,
    to_char(order_ts, 'YYYYMMDD')::int AS date_key,
    customer_id,
    product_id,
    order_ts,
    status,
    quantity,
    unit_price,
    quantity * unit_price AS total_amount
FROM clean.orders;

ALTER TABLE dwh.fact_orders ADD PRIMARY KEY (order_id);
ALTER TABLE dwh.fact_orders ADD FOREIGN KEY (date_key) REFERENCES dwh.dim_date (date_key);
ALTER TABLE dwh.fact_orders ADD FOREIGN KEY (customer_id) REFERENCES dwh.dim_customer (customer_id);
ALTER TABLE dwh.fact_orders ADD FOREIGN KEY (product_id) REFERENCES dwh.dim_product (product_id);
