{{ config(materialized='view') }}

/* stg_menu_items
   Grain: one row per menu item (fp_menu_items master, 214 rows).
   The master already holds clean category labels (Drink, Dessert, Entree,
   Side, Appetizer). The messy casing seen in M1 (DRINK, drink) exists only in
   the order export, so taking the category from the master avoids it. */

SELECT
    mi.item_id,
    mi.restaurant_id,
    TRIM(mi.item_name)        AS item_name,
    TRIM(mi.item_category)    AS item_category,
    mi.base_price
FROM {{ source('metroeats', 'fp_menu_items') }} AS mi
