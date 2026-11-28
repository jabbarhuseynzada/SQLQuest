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



-- Cleaning: raw.customers -> clean.customers

CREATE SCHEMA IF NOT EXISTS clean;

SET datestyle = 'ISO, DMY';

DROP TABLE IF EXISTS clean.orders;      -- references clean.customers, so drop it first
DROP TABLE IF EXISTS clean.customers;
CREATE TABLE clean.customers AS
WITH src AS (
    SELECT
        trim(customer_id)                                   AS customer_id,
        -- normalize spaces, then capitalize first letter of each word
        initcap(regexp_replace(trim(full_name), '\s+', ' ', 'g')) AS full_name,
        lower(trim(city))                                   AS city_key,
        trim(signup_date)                                   AS signup_date,
        NULLIF(lower(trim(email)), '')                      AS email
    FROM raw.customers
)
SELECT DISTINCT ON (customer_id)
    customer_id,
    split_part(full_name, ' ', 1) AS first_name,
    -- everything after the first word (keeps multi-part surnames)
    NULLIF(substr(full_name, length(split_part(full_name, ' ', 1)) + 2), '') AS last_name,
    CASE
        WHEN city_key IN ('baku', 'baki', 'bakı') THEN 'Bakı'
        WHEN city_key IN ('ganja', 'gence', 'gəncə') THEN 'Gəncə'
        WHEN city_key IN ('sumgait', 'sumqayit', 'sumqayıt') THEN 'Sumqayıt'
        WHEN city_key IN ('lenkeran', 'lənkəran') THEN 'Lənkəran'
        WHEN city_key IN ('sheki', 'şəki', 'seki') THEN 'Şəki'
        ELSE initcap(city_key)
    END AS city,
    signup_date::date AS signup_date,
    email
FROM src
ORDER BY customer_id;

ALTER TABLE clean.customers ADD PRIMARY KEY (customer_id);

-- Placeholder customer for orders that have no customer_id (see clean.orders)
INSERT INTO clean.customers (customer_id, first_name, last_name, city, signup_date, email)
VALUES ('UNKNOWN', 'Unknown', NULL, NULL, NULL, NULL);



-- Cleaning: raw.orders -> clean.orders
-- NOTE: rows with no customer_id are KEPT on purpose and are assigned to the placeholder customer 'UNKNOWN'.

DROP TABLE IF EXISTS clean.orders;
CREATE TABLE clean.orders AS
WITH src AS (
    -- exact duplicate rows exist in the file -> keep one copy
    SELECT DISTINCT
        trim(order_id) AS order_id,
        trim(order_ts) AS order_ts,
        COALESCE(NULLIF(trim(customer_id), ''), 'UNKNOWN') AS customer_id,
        NULLIF(trim(product_id), '') AS product_id,
        trim(quantity) AS quantity,
        trim(unit_price) AS unit_price,
        lower(trim(status)) AS status
    FROM raw.orders
)
SELECT DISTINCT ON (order_id)
    order_id,
    order_ts::timestamp AS order_ts,
    customer_id,
    product_id,
    quantity::int AS quantity,
    -- strip currency text / spaces and accept comma decimals
    replace(regexp_replace(unit_price, '[^0-9.,-]', '', 'g'), ',', '.')::numeric(10,2) AS unit_price,
    status
FROM src
ORDER BY order_id;

ALTER TABLE clean.orders ADD PRIMARY KEY (order_id);
ALTER TABLE clean.orders
    ADD CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES clean.customers (customer_id);


-- Cleaning: raw.products -> clean.products
-- Missing prices are filled with the average price of the same category.

DROP TABLE IF EXISTS clean.products;
CREATE TABLE clean.products AS
WITH src AS (
    SELECT
        trim(product_id) AS product_id,
        regexp_replace(trim(title), '\s+', ' ', 'g') AS title,
        lower(trim(category)) AS category_key,
        -- "22 AZN" -> 22, "25,00" -> 25.00, "" -> NULL
        NULLIF(replace(regexp_replace(price, '[^0-9.,]', '', 'g'), ',', '.'), '')::numeric(10,2) AS price
    FROM raw.products
),
standardized AS (
    SELECT
        product_id,
        title,
        CASE
            WHEN category_key = 'biznes' THEN 'Biznes'
            WHEN category_key IN ('bədii', 'bədi̇i̇', 'bədii ədəbiyyat')  THEN 'Bədii ədəbiyyat'
            WHEN category_key = 'it' THEN 'IT'
            WHEN category_key = 'tarix' THEN 'Tarix'
            WHEN category_key = 'texnologiya' THEN 'Texnologiya'
            WHEN category_key IN ('usaq kitablari', 'uşaq kitabları') THEN 'Uşaq kitabları'
            ELSE initcap(category_key)
        END AS category,
        price
    FROM src
)
SELECT
    product_id,
    title,
    category,
    COALESCE(price, round(avg(price) OVER (PARTITION BY category), 2))::numeric(10,2) AS price,
    (price IS NULL) AS price_is_imputed
FROM standardized
ORDER BY product_id;

ALTER TABLE clean.products ADD PRIMARY KEY (product_id);

-- Products that appear in orders but are missing in products file (P999) -> added as 'Unknown'
INSERT INTO clean.products (product_id, title, category, price, price_is_imputed)
SELECT DISTINCT product_id, 'Unknown', 'Unknown', NULL::numeric, false
FROM clean.orders
WHERE product_id NOT IN (SELECT product_id FROM clean.products);

-- Relation: orders -> products (added here because products table is created after orders)
ALTER TABLE clean.orders
    ADD CONSTRAINT fk_orders_product
    FOREIGN KEY (product_id) REFERENCES clean.products (product_id);
