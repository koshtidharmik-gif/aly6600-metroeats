{{ config(materialized='view') }}

/* stg_restaurants
   Grain: one row per restaurant (fp_restaurants master, 42 rows).
   - TRIM fixes restaurant 41, stored as "nonna's kitchen " with a trailing space (M1).
   - cuisine has 11 raw labels but 10 after LOWER(TRIM()) because of
     'Sushi' vs 'sushi' (M1), so it is standardized to lower case.
   - Restaurants 41 and 42 look like duplicates of 1 and 2 but are kept
     separate until the business confirms (M1 decision). */

SELECT
    r.restaurant_id,
    TRIM(r.restaurant_name)     AS restaurant_name,
    LOWER(TRIM(r.cuisine))      AS cuisine,
    TRIM(r.city)                AS city,
    TRIM(r.state)               AS state,
    r.zip,
    r.commission_rate,
    r.is_active
FROM {{ source('metroeats', 'fp_restaurants') }} AS r
