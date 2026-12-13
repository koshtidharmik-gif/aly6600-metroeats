{{ config(materialized='table') }}

/* fct_order_lines
   Grain: one row per item line on one order (5,011 rows).
   - order_id and line_number are degenerate dimensions (DD): they identify
     the line but have no dimension table of their own.
   - payment_method and order_status are also kept here as DD columns.
   - customer_key is looked up with the order date, so each line points to
     the customer version that was current when the order was placed.
   - LEFT JOINs are used on purpose: a missing dimension match shows up as a
     NULL key that the not_null tests catch, instead of a silently dropped row.
   - tip is NOT stored here: it belongs to the order, see fct_orders. */

SELECT
    ol.order_id,                    -- DD
    ol.line_number,                 -- DD
    dd.date_key,
    dc.customer_key,
    dr.restaurant_key,
    dm.item_key,
    dv.driver_key,
    ol.payment_method,              -- DD
    ol.order_status,                -- DD
    ol.quantity,
    ol.unit_price,
    ol.line_amount,
    ol.discount,
    ol.is_bulk_quantity
FROM {{ ref('int_order_lines') }} AS ol
LEFT JOIN {{ ref('dim_date') }} AS dd
    ON ol.order_date = dd.full_date
LEFT JOIN {{ ref('dim_customer') }} AS dc
    ON ol.customer_id = dc.customer_id
   AND ol.order_date BETWEEN dc.effective_date AND dc.expiration_date
LEFT JOIN {{ ref('dim_restaurant') }} AS dr
    ON ol.restaurant_id = dr.restaurant_id
LEFT JOIN {{ ref('dim_menu_item') }} AS dm
    ON ol.item_id = dm.item_id
LEFT JOIN {{ ref('dim_driver') }} AS dv
    ON ol.driver_id = dv.driver_id
