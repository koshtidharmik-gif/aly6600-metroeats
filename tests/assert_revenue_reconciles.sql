/* Business rule: the star schema must not gain or lose revenue.
   Compares the total line_amount in fct_order_lines with the exported
   line_total in the raw fp_orders (M2 Check E: 188,399.92 both ways).
   A JOIN that fans out or drops rows would change the total.
   Returns one row when the totals differ (0 rows = pass). */

WITH star AS (
    SELECT SUM(f.line_amount) AS star_total, COUNT(*) AS star_rows
    FROM {{ ref('fct_order_lines') }} AS f
),
raw_export AS (
    SELECT SUM(o.line_total) AS raw_total, COUNT(*) AS raw_rows
    FROM {{ source('metroeats', 'fp_orders') }} AS o
)

SELECT s.star_total, r.raw_total, s.star_rows, r.raw_rows
FROM star AS s
CROSS JOIN raw_export AS r
WHERE ROUND(s.star_total, 2) <> ROUND(r.raw_total, 2)
   OR s.star_rows <> r.raw_rows
