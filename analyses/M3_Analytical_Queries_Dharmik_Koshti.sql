/* =====================================================================
   ALY6600 Final Project Milestone 3 - Analytical queries on the star schema
   Dharmik Harishbhai Koshti

   All three queries read only the dbt marts (fct_ and dim_ tables).
   Replace dbt_dkoshti with the BigQuery dataset dbt builds into.

   Technique coverage
     Ranking function (DENSE_RANK, RANK) : Q2, Q3
     Running total (SUM OVER ORDER BY)   : Q1
     Moving average (AVG OVER ROWS)      : Q3
     LAG comparison                      : Q1
     CTE                                 : Q1, Q2, Q3
   ===================================================================== */


-- Q1: How does delivered revenue change month to month, and what is the
--     running total since January 2024?
--     Revenue comes from fct_orders.order_subtotal (one row per order), so
--     no order is counted twice. February 2025 is a partial month (data
--     ends 2025-02-04), so its drop is not a real decline. The first month
--     has no previous month, so its change is NULL.
WITH monthly AS (
    SELECT
        d.year_num,
        d.month_num,
        d.month_name,
        COUNT(*)                        AS delivered_orders,
        SUM(f.order_subtotal)           AS monthly_revenue
    FROM `aly6600-lab1.dbt_dkoshti.fct_orders` AS f
    JOIN `aly6600-lab1.dbt_dkoshti.dim_date`   AS d
        ON f.date_key = d.date_key
    WHERE f.order_status = 'delivered'
    GROUP BY d.year_num, d.month_num, d.month_name
)
SELECT
    m.year_num,
    m.month_name,
    m.delivered_orders,
    ROUND(m.monthly_revenue, 2)                         AS monthly_revenue,
    ROUND(SUM(m.monthly_revenue) OVER (
        ORDER BY m.year_num, m.month_num
    ), 2)                                               AS running_total_revenue,
    ROUND(m.monthly_revenue - LAG(m.monthly_revenue) OVER (
        ORDER BY m.year_num, m.month_num
    ), 2)                                               AS change_vs_prev_month
FROM monthly AS m
ORDER BY m.year_num, m.month_num;


-- Q2: Which three menu items earn the most delivered revenue within each
--     menu category?
--     Quantity-99 lines are excluded (is_bulk_quantity = FALSE) so one
--     suspicious bulk line cannot push an item to the top of its category.
--     DENSE_RANK gives tied items the same rank without skipping numbers.
WITH item_revenue AS (
    SELECT
        i.item_category,
        i.item_name,
        i.restaurant_name,
        SUM(f.quantity)                 AS units_sold,
        SUM(f.line_amount)              AS item_revenue
    FROM `aly6600-lab1.dbt_dkoshti.fct_order_lines` AS f
    JOIN `aly6600-lab1.dbt_dkoshti.dim_menu_item`   AS i
        ON f.item_key = i.item_key
    WHERE f.order_status = 'delivered'
      AND f.is_bulk_quantity = FALSE
    GROUP BY i.item_category, i.item_name, i.restaurant_name
),
ranked AS (
    SELECT
        ir.*,
        DENSE_RANK() OVER (
            PARTITION BY ir.item_category
            ORDER BY ir.item_revenue DESC
        )                               AS rank_in_category
    FROM item_revenue AS ir
)
SELECT
    r.item_category,
    r.rank_in_category,
    r.item_name,
    r.restaurant_name,
    r.units_sold,
    ROUND(r.item_revenue, 2)            AS item_revenue
FROM ranked AS r
WHERE r.rank_in_category <= 3
ORDER BY r.item_category, r.rank_in_category;


-- Q3: For each cuisine, how many orders are delivered each month, what is
--     the three-month moving average, and how does the cuisine rank
--     against the others in that month?
--     The moving average smooths month-to-month noise. Cuisine comes from
--     dim_restaurant, where 'Sushi' and 'sushi' were merged by LOWER(TRIM()).
WITH cuisine_month AS (
    SELECT
        r.cuisine,
        d.year_num,
        d.month_num,
        d.month_name,
        COUNT(*)                        AS delivered_orders
    FROM `aly6600-lab1.dbt_dkoshti.fct_orders`     AS f
    JOIN `aly6600-lab1.dbt_dkoshti.dim_restaurant` AS r
        ON f.restaurant_key = r.restaurant_key
    JOIN `aly6600-lab1.dbt_dkoshti.dim_date`       AS d
        ON f.date_key = d.date_key
    WHERE f.order_status = 'delivered'
    GROUP BY r.cuisine, d.year_num, d.month_num, d.month_name
)
SELECT
    cm.cuisine,
    cm.year_num,
    cm.month_name,
    cm.delivered_orders,
    ROUND(AVG(cm.delivered_orders) OVER (
        PARTITION BY cm.cuisine
        ORDER BY cm.year_num, cm.month_num
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 1)                               AS moving_avg_3_month,
    RANK() OVER (
        PARTITION BY cm.year_num, cm.month_num
        ORDER BY cm.delivered_orders DESC
    )                                   AS cuisine_rank_in_month
FROM cuisine_month AS cm
ORDER BY cm.cuisine, cm.year_num, cm.month_num;
