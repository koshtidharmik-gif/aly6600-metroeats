/* Business rule: every item line must have a positive amount.
   line_amount = unit_price x quantity. M1 found no non-positive prices or
   quantities; this test fails if a future load brings a zero or negative
   line that would understate revenue. Returns the bad rows (0 = pass). */

SELECT
    f.order_id,
    f.line_number,
    f.line_amount
FROM {{ ref('fct_order_lines') }} AS f
WHERE f.line_amount <= 0
