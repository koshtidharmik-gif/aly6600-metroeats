/* Grain rule: (order_id, line_number) identifies one item line.
   (order_id, item_id) alone repeats in 23 groups (M1), which is why
   line_number exists. Returns duplicated pairs (0 rows = pass). */

SELECT
    s.order_id,
    s.line_number,
    COUNT(*) AS rows_per_key
FROM {{ ref('stg_orders') }} AS s
GROUP BY s.order_id, s.line_number
HAVING COUNT(*) > 1
