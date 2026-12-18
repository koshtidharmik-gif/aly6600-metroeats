# MetroEats Data Warehouse — dbt + BigQuery + Tableau

**Course:** ALY 6600 Data Warehousing & Querying, Northeastern University
**Author:** Dharmik Harishbhai Koshti
**Final Project:** Milestones 3 & 4

MetroEats is a food-delivery platform. This repository turns its raw order, customer, restaurant, menu and driver tables into a **Kimball star schema** in BigQuery using **dbt**. The resulting marts feed a **Tableau dashboard** that tracks delivered revenue, restaurant performance and menu-item sales.

---

## 1. Business questions

1. How much delivered revenue does MetroEats earn each month, and how is it trending?
2. Which restaurants (and cuisines) bring in the most delivered revenue?
3. Which menu items sell best within each category?
4. What do the headline KPIs look like (orders, revenue, average order value, average tip), and how do they change by cuisine?

---

## 2. Architecture

```
BigQuery raw (aly6600-lab1.final_project)
   fp_orders, fp_customers, fp_restaurants, fp_menu_items, fp_drivers
        │
        ▼
staging (views)        stg_orders, stg_customers, stg_restaurants,
                       stg_menu_items, stg_drivers
        │                ─ rename, trim, LOWER() on text codes,
        │                  line_number via ROW_NUMBER()
        ▼
intermediate (views)   int_order_lines  (line_amount, order_date, bulk flag)
                       int_orders       (one row per order: tip, discount)
        │
        ├── snapshot   snap_customers  (SCD Type 2 on city/state/zip)
        ▼
marts (tables)         dim_customer, dim_restaurant, dim_menu_item,
                       dim_driver, dim_date, fct_order_lines, fct_orders
        │
        ▼
Tableau Cloud dashboard
```

Target dataset: `aly6600-lab1.dbt_dkoshti`

---

## 3. Star schema

| Table | Grain | Notes |
|---|---|---|
| `fct_order_lines` | One row per menu item on an order | Measures: quantity, unit_price, line_amount, discount. Flag: `is_bulk_quantity` |
| `fct_orders` | One row per order | Measures: order_subtotal, tip, total_discount, item_line_count. Holds the tip so it is never repeated across lines |
| `dim_customer` | One row per customer **version** | SCD Type 2: `effective_date`, `expiration_date`, `is_current` |
| `dim_restaurant` | One row per restaurant | Cuisine, city, status, commission rate |
| `dim_menu_item` | One row per menu item | Category, price, restaurant attributes flattened in |
| `dim_driver` | One row per driver | |
| `dim_date` | One row per calendar day | Smart key `date_key` = YYYYMMDD |

Payment method and order status are stored as **degenerate dimensions** on the facts.

---

## 4. Key design decisions

| # | Decision | Why |
|---|---|---|
| 1 | **Line-item grain** for the main fact | Lets us analyse menu items and categories, not just orders |
| 2 | **Separate `fct_orders`** for order-level measures | Tip is recorded once per order. Putting it on line rows would multiply it |
| 3 | Dimensions built from the **master tables** | Master tables are the source of truth for attributes |
| 4 | **SCD Type 2 on customer city** | Revenue stays tied to where the customer lived *at the time of the order* |
| 5 | **Keep quantity-99 rows and flag them** (`is_bulk_quantity`) | Nothing is deleted. Analyses can exclude them with a simple filter |
| 6 | Payment method / status as **degenerate dimensions** | Too few attributes to justify their own tables |
| 7 | **Restaurant locations kept separate** (e.g. *El Toro*, *El Toro #3*) | Each location is its own business unit with its own ID |
| 8 | **NULLs kept**, not replaced with guesses | Missing discounts are counted in `discount_lines_missing` instead of being invented |

---

## 5. How to run

Prerequisites: a dbt Cloud (or dbt Core) project connected to BigQuery with read access to `aly6600-lab1.final_project`.

```bash
dbt debug        # check the connection
dbt snapshot     # build snap_customers (SCD Type 2 history)
dbt run          # build 14 models: 5 staging, 2 intermediate, 7 marts
dbt test         # run 29 data tests
```

Run `dbt snapshot` **before** `dbt run`, because `dim_customer` reads from the snapshot.

---

## 6. Data tests (29 total, all passing)

- **25 generic tests** in `staging.yml` and `marts.yml`: `unique`, `not_null`, `relationships`, `accepted_values`.
- **4 custom tests** in `tests/`:
  - `assert_line_amount_positive`: no line has a zero or negative amount.
  - `assert_revenue_reconciles`: fact revenue matches the source (188,399.92 across 5,011 rows).
  - `assert_one_current_version_per_customer`: each customer has exactly one `is_current = 'Y'` row.
  - `assert_order_line_key_unique`: the fact's line key is unique.

---

## 7. SCD Type 2 demonstration

Customer 5 was moved from **Austin** to **Round Rock** in the source table, then the snapshot and models were re-run:

| customer_key | customer_id | city | effective_date | expiration_date | is_current |
|---|---|---|---|---|---|
| 5 | 5 | Austin | 1900-01-01 | 2026-12-12 | N |
| 6 | 5 | Round Rock | 2026-12-13 | 9999-12-31 | Y |

Orders join to the customer version whose date range contains the order date.

---

## 8. Dashboard (Milestone 4)

**Workbook:** MetroEats_Dashboard_Dharmik_Koshti (Tableau Cloud, requires site login; a PDF export is submitted alongside)

| View | Data source | What it shows |
|---|---|---|
| KPIs | Orders | Avg order value **$72.72**, delivered orders **2,303**, delivered revenue **$167,471.18**, avg tip **$3.07** |
| Monthly revenue trend | Orders | Delivered revenue by month, Jan 2024 – Feb 2025 |
| Top restaurants | Orders | Top 10 restaurant locations by delivered revenue, colored by cuisine |
| Top 3 menu items per category | Order lines | `RANK_DENSE` per category, bulk (qty 99) lines excluded |

**Two data sources, on purpose.** Order-level views use `fct_orders`, and item-level views use `fct_order_lines`. Mixing them in one source would repeat each order's tip on every line and inflate it.

**Filters.**
- Both data sources have a data-source filter of `order_status = 'delivered'`.
- A **Cuisine** dropdown drives the KPIs, the trend and the top restaurants together.
- The Cuisine filter is added to context, so the top-10 list is recalculated within the chosen cuisine.

**Example insight.** Selecting *thai* shows 230 orders and $21,448.97 in revenue. Its average order value is **$93.26**, about $20 above the platform average.

---

## 9. Limitations

- **February 2025 is a partial month** ($555), so the drop at the end of the trend line is not a real decline.
- **The customer 5 city change was made for the demo.** The Round Rock version exists because the source row was edited to show SCD Type 2. It is not real customer behaviour.
- **Surrogate keys can shift between full rebuilds.** Keys are generated with `ROW_NUMBER()`, so rebuilding from scratch may renumber them. Natural keys (`customer_id`, etc.) stay stable.
- **The dashboard is hosted on Tableau Cloud**, so viewing the live link needs a site login.
- **The menu-items view is not filtered by cuisine**, because it uses the item-level data source.

---

## 10. Repository structure

```
models/
  staging/        sources.yml, staging.yml, stg_*.sql
  intermediate/   int_order_lines.sql, int_orders.sql
  marts/          dim_*.sql, fct_*.sql, marts.yml
snapshots/        snap_customers.sql
tests/            4 custom singular tests
dbt_project.yml
```
