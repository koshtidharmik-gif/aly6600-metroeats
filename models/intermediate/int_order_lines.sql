{{ config(materialized='view') }}

/* int_order_lines
   Grain: one row per item line (5,011 rows), same as stg_orders.
   Adds the calculated columns the fact table needs:
   - order_date: the calendar date used to find date_key and the
     customer version that was current when the order was placed.
   - line_amount: unit_price x quantity. M1 found 0 mismatches with the
     exported line_total, so the total is calculated instead of stored.
   - is_bulk_quantity: TRUE for the 62 quantity-99 lines (M1). They are
     kept (decision 5a) but flagged so averages can exclude them. */

SELECT
    ol.order_id,
    ol.line_number,
    DATE(ol.order_datetime)             AS order_date,
    ol.order_datetime,
    ol.customer_id,
    ol.restaurant_id,
    ol.driver_id,
    ol.item_id,
    ol.payment_method,
    ol.order_status,
    ol.unit_price,
    ol.quantity,
    ol.unit_price * ol.quantity         AS line_amount,
    ol.discount,
    ol.tip,
    ol.quantity = 99                    AS is_bulk_quantity
FROM {{ ref('stg_orders') }} AS ol
