with dates as (
    select distinct cast(purchased_at as date) as date_day
    from {{ ref('stg_orders') }}
    where purchased_at is not null
)

select
    date_day,
    extract(year from date_day) as calendar_year,
    extract(quarter from date_day) as calendar_quarter,
    extract(month from date_day) as calendar_month,
    extract(day from date_day) as day_of_month,
    {{ dbt.date_trunc('month', 'date_day') }} as month_start
from dates