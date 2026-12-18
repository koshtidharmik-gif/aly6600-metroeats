/* =====================================================================
   ALY6600 Final Project Milestone 3 - DDL for the MetroEats star schema
   Dharmik Harishbhai Koshti

   Business process : food-delivery ordering (customers ordering menu items)
   Grain (main fact): one row per item line on one order
   Second fact      : one row per order (holds the order-level tip)

   The dbt project builds these same tables with CTAS (materialized='table').
   These statements document the structure: surrogate keys, natural keys,
   data types, NOT NULL constraints and the SCD Type 2 columns.
   BigQuery accepts PRIMARY KEY / FOREIGN KEY only as NOT ENFORCED, so the
   dbt tests (unique, not_null, relationships) do the actual enforcement.
   The 9999-12-31 and 'Y' values are set when rows are loaded, not here.
   ===================================================================== */


-- ---------------------------------------------------------------------
-- dim_date: one row per order date. date_key is a YYYYMMDD smart key.
-- ---------------------------------------------------------------------
CREATE TABLE dim_date (
    date_key        INT64   NOT NULL,   -- smart key, e.g. 20240101
    full_date       DATE    NOT NULL,   -- natural key
    day_of_week     STRING,             -- Monday ... Sunday
    day_type        STRING,             -- Weekday / Weekend
    month_num       INT64,
    month_name      STRING,
    quarter_num     INT64,
    year_num        INT64,
    PRIMARY KEY (date_key) NOT ENFORCED
);


-- ---------------------------------------------------------------------
-- dim_customer: one row per customer VERSION (SCD Type 2 on address).
-- ---------------------------------------------------------------------
CREATE TABLE dim_customer (
    customer_key        INT64   NOT NULL,   -- surrogate key
    customer_id         INT64   NOT NULL,   -- natural key (source customer_id)
    first_name          STRING,             -- Type 1
    last_name           STRING,             -- Type 1
    email               STRING,             -- Type 1 (NULL for 20 customers)
    phone               STRING,             -- Type 1 (NULL for 41 customers)
    city                STRING,             -- Type 2
    state               STRING,             -- Type 2
    zip                 STRING,             -- Type 2 (STRING keeps leading zeros)
    loyalty_tier        STRING,             -- Type 1
    signup_date         DATE,               -- Type 0
    version_number      INT64   NOT NULL,   -- 1 = first version
    effective_date      DATE    NOT NULL,   -- SCD admin column
    expiration_date     DATE    NOT NULL,   -- SCD admin column, 9999-12-31 while current
    is_current          STRING  NOT NULL,   -- SCD admin column, 'Y' or 'N'
    PRIMARY KEY (customer_key) NOT ENFORCED
);


-- ---------------------------------------------------------------------
-- dim_restaurant: one row per restaurant (all 42 from the master).
-- ---------------------------------------------------------------------
CREATE TABLE dim_restaurant (
    restaurant_key      INT64   NOT NULL,   -- surrogate key
    restaurant_id       INT64   NOT NULL,   -- natural key
    restaurant_name     STRING,
    cuisine             STRING,             -- standardized with LOWER(TRIM())
    city                STRING,
    state               STRING,
    zip                 STRING,
    commission_rate     NUMERIC,            -- non-additive rate
    restaurant_status   STRING,             -- Active / Inactive
    PRIMARY KEY (restaurant_key) NOT ENFORCED
);


-- ---------------------------------------------------------------------
-- dim_menu_item: one row per menu item (all 214), restaurant flattened in.
-- ---------------------------------------------------------------------
CREATE TABLE dim_menu_item (
    item_key            INT64   NOT NULL,   -- surrogate key
    item_id             INT64   NOT NULL,   -- natural key
    item_name           STRING,
    item_category       STRING,             -- Drink, Dessert, Entree, Side, Appetizer
    base_price          NUMERIC,            -- current menu price (non-additive)
    restaurant_id       INT64,              -- flattened from restaurants
    restaurant_name     STRING,             -- flattened from restaurants
    restaurant_cuisine  STRING,             -- flattened from restaurants
    PRIMARY KEY (item_key) NOT ENFORCED
);


-- ---------------------------------------------------------------------
-- dim_driver: one row per driver (30 from the master).
-- ---------------------------------------------------------------------
CREATE TABLE dim_driver (
    driver_key      INT64   NOT NULL,   -- surrogate key
    driver_id       INT64   NOT NULL,   -- natural key
    driver_name     STRING,
    vehicle_type    STRING,
    region          STRING,
    driver_status   STRING,
    hire_date       DATE,
    hire_year       INT64,
    PRIMARY KEY (driver_key) NOT ENFORCED
);


-- ---------------------------------------------------------------------
-- fct_order_lines: one row per item line on one order (5,011 rows).
-- ---------------------------------------------------------------------
CREATE TABLE fct_order_lines (
    order_id            INT64   NOT NULL,   -- DD
    line_number         INT64   NOT NULL,   -- DD
    date_key            INT64   NOT NULL,   -- FK -> dim_date
    customer_key        INT64   NOT NULL,   -- FK -> dim_customer (version valid on order date)
    restaurant_key      INT64   NOT NULL,   -- FK -> dim_restaurant
    item_key            INT64   NOT NULL,   -- FK -> dim_menu_item
    driver_key          INT64   NOT NULL,   -- FK -> dim_driver
    payment_method      STRING,             -- DD
    order_status        STRING,             -- DD
    quantity            INT64,              -- fully additive
    unit_price          NUMERIC,            -- non-additive
    line_amount         NUMERIC,            -- fully additive (unit_price x quantity)
    discount            NUMERIC,            -- fully additive, NULL kept
    is_bulk_quantity    BOOL,               -- flag for the 62 quantity-99 lines
    PRIMARY KEY (order_id, line_number) NOT ENFORCED,
    FOREIGN KEY (date_key)       REFERENCES dim_date (date_key)             NOT ENFORCED,
    FOREIGN KEY (customer_key)   REFERENCES dim_customer (customer_key)     NOT ENFORCED,
    FOREIGN KEY (restaurant_key) REFERENCES dim_restaurant (restaurant_key) NOT ENFORCED,
    FOREIGN KEY (item_key)       REFERENCES dim_menu_item (item_key)        NOT ENFORCED,
    FOREIGN KEY (driver_key)     REFERENCES dim_driver (driver_key)         NOT ENFORCED
);


-- ---------------------------------------------------------------------
-- fct_orders: one row per order (2,600 rows). Holds the order-level tip.
-- ---------------------------------------------------------------------
CREATE TABLE fct_orders (
    order_id                INT64   NOT NULL,   -- DD, grain of the table
    date_key                INT64   NOT NULL,   -- FK -> dim_date
    customer_key            INT64   NOT NULL,   -- FK -> dim_customer
    restaurant_key          INT64   NOT NULL,   -- FK -> dim_restaurant
    driver_key              INT64   NOT NULL,   -- FK -> dim_driver
    payment_method          STRING,             -- DD
    order_status            STRING,             -- DD
    item_line_count         INT64,              -- fully additive
    total_quantity          INT64,              -- fully additive
    order_subtotal          NUMERIC,            -- fully additive
    total_discount          NUMERIC,            -- fully additive, NULL if no discount recorded
    discount_lines_missing  INT64,              -- fully additive count of NULL discounts
    tip                     NUMERIC,            -- fully additive at order grain, NULL kept
    has_bulk_line           BOOL,               -- TRUE if the order has a quantity-99 line
    PRIMARY KEY (order_id) NOT ENFORCED,
    FOREIGN KEY (date_key)       REFERENCES dim_date (date_key)             NOT ENFORCED,
    FOREIGN KEY (customer_key)   REFERENCES dim_customer (customer_key)     NOT ENFORCED,
    FOREIGN KEY (restaurant_key) REFERENCES dim_restaurant (restaurant_key) NOT ENFORCED,
    FOREIGN KEY (driver_key)     REFERENCES dim_driver (driver_key)         NOT ENFORCED
);
