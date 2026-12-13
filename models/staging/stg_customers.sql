{{ config(materialized='view') }}

/* stg_customers
   Grain: one row per customer (fp_customers master, 200 rows).
   Cleans text with TRIM so stray spaces cannot split one value into two.
   zip stays STRING because 19 ZIPs start with a zero (M1). */

SELECT
    c.customer_id,
    TRIM(c.first_name)      AS first_name,
    TRIM(c.last_name)       AS last_name,
    LOWER(TRIM(c.email))    AS email,          -- 20 NULLs kept as NULL (M1)
    c.phone,                                   -- 41 NULLs kept as NULL (M1)
    TRIM(c.city)            AS city,
    TRIM(c.state)           AS state,
    c.zip,
    TRIM(c.loyalty_tier)    AS loyalty_tier,
    c.signup_date
FROM {{ source('metroeats', 'fp_customers') }} AS c
