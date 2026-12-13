{{ config(materialized='table') }}

/* dim_restaurant  (all attributes Type 1)
   Grain: one row per restaurant, built from the master table so all 42
   restaurants are kept, including 41 and 42 that have no orders
   (M2 Evolution Note: building from fp_orders kept only 40). */

SELECT
    ROW_NUMBER() OVER (ORDER BY r.restaurant_id)    AS restaurant_key,
    r.restaurant_id,
    r.restaurant_name,
    r.cuisine,
    r.city,
    r.state,
    r.zip,
    r.commission_rate,
    CASE WHEN r.is_active = 1
         THEN 'Active' ELSE 'Inactive' END          AS restaurant_status
FROM {{ ref('stg_restaurants') }} AS r
