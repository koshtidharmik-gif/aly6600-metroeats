{{ config(materialized='table') }}

/* fct_orders
   Grain: one row per order (2,600 rows).
   Exists because tip belongs to the order, not the item line. Storing it
   on fct_order_lines would repeat it on every line and overcount it, the
   problem found in the M2 tips comparison (decision 2a). */

SELECT
    o.order_id,                     -- DD
    dd.date_key,
    dc.customer_key,
    dr.restaurant_key,
    dv.driver_key,
    o.payment_method,               -- DD
    o.order_status,                 -- DD
    o.item_line_count,
    o.total_quantity,
    o.order_subtotal,
    o.total_discount,
    o.discount_lines_missing,
    o.tip,
    o.has_bulk_line
FROM {{ ref('int_orders') }} AS o
LEFT JOIN {{ ref('dim_date') }} AS dd
    ON o.order_date = dd.full_date
LEFT JOIN {{ ref('dim_customer') }} AS dc
    ON o.customer_id = dc.customer_id
   AND o.order_date BETWEEN dc.effective_date AND dc.expiration_date
LEFT JOIN {{ ref('dim_restaurant') }} AS dr
    ON o.restaurant_id = dr.restaurant_id
LEFT JOIN {{ ref('dim_driver') }} AS dv
    ON o.driver_id = dv.driver_id
