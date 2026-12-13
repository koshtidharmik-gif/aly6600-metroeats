{{ config(materialized='view') }}

/* stg_orders
   Grain: one row per item line on an order (5,011 rows).
   - line_number is generated because (order_id, item_id) repeats in 23
     groups (M1 Observation 2). PK = (order_id, line_number).
     The ORDER BY matches M2's order_lines_3nf, so line numbers agree.
   - payment_method and order_status are standardized with LOWER(TRIM()):
     5 raw labels each become 3 methods and 2 statuses (M1).
   - Customer, restaurant and item descriptions are NOT kept here; they come
     from the master tables through the dimensions.
   - discount and tip NULLs are kept as NULL (M1 Observation 1). */

SELECT
    o.order_id,
    ROW_NUMBER() OVER (
        PARTITION BY o.order_id
        ORDER BY o.item_id, o.quantity, o.unit_price, o.discount
    )                                   AS line_number,
    o.order_datetime,
    o.customer_id,
    o.restaurant_id,
    o.driver_id,
    o.item_id,
    o.unit_price,
    o.quantity,
    o.discount,
    o.tip,
    LOWER(TRIM(o.payment_method))       AS payment_method,
    LOWER(TRIM(o.order_status))         AS order_status
FROM {{ source('metroeats', 'fp_orders') }} AS o
