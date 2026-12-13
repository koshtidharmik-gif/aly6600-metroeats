{{ config(materialized='view') }}

/* int_orders
   Grain: one row per order (2,600 rows).
   Rolls item lines up to the order so tip can be stored once per order.
   M1 found 0 orders with inconsistent tips, and M2 Check B found every
   order has exactly one customer, restaurant, driver, payment method and
   status, so MAX() returns that single value. */

SELECT
    ol.order_id,
    MAX(ol.order_date)                  AS order_date,
    MAX(ol.order_datetime)              AS order_datetime,
    MAX(ol.customer_id)                 AS customer_id,
    MAX(ol.restaurant_id)               AS restaurant_id,
    MAX(ol.driver_id)                   AS driver_id,
    MAX(ol.payment_method)              AS payment_method,
    MAX(ol.order_status)                AS order_status,
    COUNT(*)                            AS item_line_count,
    SUM(ol.quantity)                    AS total_quantity,
    SUM(ol.line_amount)                 AS order_subtotal,
    SUM(ol.discount)                    AS total_discount,      -- SUM skips NULL discounts
    SUM(CASE WHEN ol.discount IS NULL THEN 1 ELSE 0 END)
                                        AS discount_lines_missing,
    MAX(ol.tip)                         AS tip,                 -- one tip per order, NULL kept
    MAX(CASE WHEN ol.is_bulk_quantity THEN 1 ELSE 0 END) = 1
                                        AS has_bulk_line
FROM {{ ref('int_order_lines') }} AS ol
GROUP BY ol.order_id
