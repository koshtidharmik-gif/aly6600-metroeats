{{ config(materialized='table') }}

/* dim_menu_item  (all attributes Type 1)
   Grain: one row per menu item (all 214 from the master table).
   The restaurant name and cuisine are flattened into this dimension, so a
   menu report does not need an extra JOIN through restaurants. In the M1/M2
   normalized design these lived in a separate restaurants table. */

SELECT
    ROW_NUMBER() OVER (ORDER BY mi.item_id)     AS item_key,
    mi.item_id,
    mi.item_name,
    mi.item_category,
    mi.base_price,
    mi.restaurant_id,
    r.restaurant_name,
    r.cuisine                                   AS restaurant_cuisine
FROM {{ ref('stg_menu_items') }} AS mi
LEFT JOIN {{ ref('stg_restaurants') }} AS r
    ON mi.restaurant_id = r.restaurant_id
