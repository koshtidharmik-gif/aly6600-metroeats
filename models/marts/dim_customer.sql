{{ config(materialized='table') }}

/* dim_customer  (SCD Type 2 on address)
   Grain: one row per customer VERSION. A customer whose city changes has
   two rows: the old one closed (is_current = 'N') and the new one open.
   - Type 2 columns (city, state, zip) and the validity dates come from
     the snapshot snap_customers.
   - Type 1 columns (names, email, phone, loyalty_tier) come from the
     current staging row, so a correction overwrites every version.
   - signup_date is Type 0: it never changes.
   - customer_key is the surrogate key. It is needed because customer_id
     repeats once a customer has two versions (Module 12, slide 18).
   - The first version of each customer is valid from 1900-01-01, so
     orders placed before the first snapshot still find a version.
   - Closed versions end the day before the next version starts and
     open versions end on 9999-12-31 instead of NULL (Module 12, slide 15). */

WITH versions AS (
    SELECT
        s.customer_id,
        s.city,
        s.state,
        s.zip,
        s.dbt_valid_from,
        s.dbt_valid_to,
        ROW_NUMBER() OVER (
            PARTITION BY s.customer_id
            ORDER BY s.dbt_valid_from
        ) AS version_number
    FROM {{ ref('snap_customers') }} AS s
)

SELECT
    ROW_NUMBER() OVER (ORDER BY v.customer_id, v.version_number)
                                                AS customer_key,
    v.customer_id,
    c.first_name,
    c.last_name,
    c.email,
    c.phone,
    v.city,
    v.state,
    v.zip,
    c.loyalty_tier,
    c.signup_date,
    v.version_number,
    CASE WHEN v.version_number = 1
         THEN DATE '1900-01-01'
         ELSE DATE(v.dbt_valid_from) END        AS effective_date,
    COALESCE(DATE_SUB(DATE(v.dbt_valid_to), INTERVAL 1 DAY),
             DATE '9999-12-31')                 AS expiration_date,
    CASE WHEN v.dbt_valid_to IS NULL
         THEN 'Y' ELSE 'N' END                  AS is_current
FROM versions AS v
JOIN {{ ref('stg_customers') }} AS c
    ON v.customer_id = c.customer_id
