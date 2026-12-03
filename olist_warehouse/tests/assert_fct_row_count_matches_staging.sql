with f as (select count(*) as n from {{ ref('fct_order_items') }}),
s as (select count(*) as n from {{ ref('stg_order_items') }})

select *
from f cross join s
where f.n <> s.n