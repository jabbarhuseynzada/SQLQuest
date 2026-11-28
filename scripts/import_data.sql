CREATE SCHEMA IF NOT EXISTS raw;

DROP TABLE IF EXISTS raw.customers;
CREATE TABLE raw.customers (
    customer_id text, full_name text, city text, signup_date text, email text
);
COPY raw.customers FROM '/data/customers.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

DROP TABLE IF EXISTS raw.products;
CREATE TABLE raw.products (
    product_id text, title text, category text, price text
);
COPY raw.products FROM '/data/products.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

DROP TABLE IF EXISTS raw.orders;
CREATE TABLE raw.orders (
    order_id text, order_ts text, customer_id text, product_id text,
    quantity text, unit_price text, status text
);
COPY raw.orders FROM '/data/orders_2026_08_10.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
