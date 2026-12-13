{{ config(materialized='view') }}

/* stg_drivers
   Grain: one row per driver (fp_drivers master, 30 rows).
   M2 had no drivers table because fp_orders carries only driver_id.
   The master table supplies the driver attributes for dim_driver. */

SELECT
    d.driver_id,
    TRIM(d.driver_name)     AS driver_name,
    TRIM(d.vehicle_type)    AS vehicle_type,
    TRIM(d.region)          AS region,
    TRIM(d.status)          AS driver_status,
    d.hire_date
FROM {{ source('metroeats', 'fp_drivers') }} AS d
