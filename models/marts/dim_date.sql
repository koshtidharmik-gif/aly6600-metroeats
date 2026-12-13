{{ config(materialized='table') }}

/* dim_date
   Grain: one row per calendar date that has at least one order
   (orders run 2024-01-01 to 2025-02-04).
   date_key is a "smart key" in YYYYMMDD form (e.g. 20240101), built with
   EXTRACT so it sorts in date order. It is not a ROW_NUMBER key. */

WITH order_dates AS (
    SELECT DISTINCT ol.order_date AS full_date
    FROM {{ ref('int_order_lines') }} AS ol
)

SELECT
    EXTRACT(YEAR FROM od.full_date) * 10000
      + EXTRACT(MONTH FROM od.full_date) * 100
      + EXTRACT(DAY FROM od.full_date)              AS date_key,
    od.full_date,
    CASE EXTRACT(DAYOFWEEK FROM od.full_date)       -- 1 = Sunday ... 7 = Saturday
        WHEN 1 THEN 'Sunday'    WHEN 2 THEN 'Monday'
        WHEN 3 THEN 'Tuesday'   WHEN 4 THEN 'Wednesday'
        WHEN 5 THEN 'Thursday'  WHEN 6 THEN 'Friday'
        ELSE 'Saturday'
    END                                             AS day_of_week,
    CASE WHEN EXTRACT(DAYOFWEEK FROM od.full_date) IN (1, 7)
         THEN 'Weekend' ELSE 'Weekday' END          AS day_type,
    EXTRACT(MONTH FROM od.full_date)                AS month_num,
    CASE EXTRACT(MONTH FROM od.full_date)
        WHEN 1 THEN 'January'   WHEN 2 THEN 'February'  WHEN 3 THEN 'March'
        WHEN 4 THEN 'April'     WHEN 5 THEN 'May'       WHEN 6 THEN 'June'
        WHEN 7 THEN 'July'      WHEN 8 THEN 'August'    WHEN 9 THEN 'September'
        WHEN 10 THEN 'October'  WHEN 11 THEN 'November' ELSE 'December'
    END                                             AS month_name,
    EXTRACT(QUARTER FROM od.full_date)              AS quarter_num,
    EXTRACT(YEAR FROM od.full_date)                 AS year_num
FROM order_dates AS od
