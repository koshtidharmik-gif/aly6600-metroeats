/* SCD Type 2 rule: each customer has exactly one current version.
   If the snapshot left two open rows for one customer, the Type 2 lookup
   in the fact tables would match both and double that customer's orders.
   Returns customers whose current-row count is not 1 (0 rows = pass). */

SELECT
    d.customer_id,
    SUM(CASE WHEN d.is_current = 'Y' THEN 1 ELSE 0 END) AS current_versions
FROM {{ ref('dim_customer') }} AS d
GROUP BY d.customer_id
HAVING SUM(CASE WHEN d.is_current = 'Y' THEN 1 ELSE 0 END) <> 1
