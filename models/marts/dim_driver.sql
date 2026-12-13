{{ config(materialized='table') }}

/* dim_driver  (all attributes Type 1)
   Grain: one row per driver (30 rows from the master table). */

SELECT
    ROW_NUMBER() OVER (ORDER BY d.driver_id)    AS driver_key,
    d.driver_id,
    d.driver_name,
    d.vehicle_type,
    d.region,
    d.driver_status,
    d.hire_date,
    EXTRACT(YEAR FROM d.hire_date)              AS hire_year
FROM {{ ref('stg_drivers') }} AS d
