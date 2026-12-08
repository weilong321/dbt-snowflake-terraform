with f as (select sum(price) as total from {{ ref('fct_order_items') }}),
s as (select sum(price) as total from {{ ref('stg_order_items') }})

select *
from f cross join s
where f.total <> s.total