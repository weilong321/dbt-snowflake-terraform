with items as (
    select * from {{ ref('stg_order_items') }}
),

orders as (
    select * from {{ ref('stg_orders') }}
),

customers as (
    select customer_id, customer_unique_id
    from {{ ref('stg_customers') }}
)

select
    i.order_item_key,
    i.order_id,
    i.order_item_id,
    c.customer_unique_id as customer_key,
    i.product_id,
    i.seller_id,
    cast(o.purchased_at as date) as purchase_date,
    o.order_status,
    i.price,
    i.freight_value,
    i.price + i.freight_value as item_total,
    o.purchased_at,
    o.delivered_at,
    {{ dbt.datediff('o.purchased_at', 'o.delivered_at', 'day') }} as delivery_days
from items i
left join orders o on o.order_id = i.order_id
left join customers c on c.customer_id = o.customer_id