with customers as (
    select * from {{ ref('stg_customers') }}
),

orders as (
    select customer_id, purchased_at from {{ ref('stg_orders') }}
),

ranked as (
    select
        c.customer_unique_id,
        c.zip_code_prefix,
        c.customer_city,
        c.customer_state,
        row_number() over (
            partition by c.customer_unique_id
            order by o.purchased_at desc nulls last
        ) as rn
    from customers c
    left join orders o on o.customer_id = c.customer_id
)

select
    customer_unique_id,
    zip_code_prefix,
    customer_city,
    customer_state
from ranked
where rn = 1