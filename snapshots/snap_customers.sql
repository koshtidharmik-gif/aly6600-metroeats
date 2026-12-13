{% snapshot snap_customers %}

{{ config(
    target_schema=target.schema,
    unique_key='customer_id',
    strategy='check',
    check_cols=['city', 'state', 'zip']
) }}

/* SCD Type 2 on the customer address (city, state, zip).
   Business scenario: customer 5 is Austin in the master table but appears
   once as Round Rock in the order export (M1 Question 2). If a customer
   moves, each order must stay with the city the customer lived in when
   the order was placed. A change to any of these three columns creates a
   new version row; the old row gets a dbt_valid_to date. */

SELECT
    customer_id,
    city,
    state,
    zip
FROM {{ source('metroeats', 'fp_customers') }}

{% endsnapshot %}
