-- mart_debt_trend: bad debt by quarter (direction cho executive)
with txn as (
    select * from {{ ref('stg_raw_synthea__claims_transactions') }}
),

quarterly as (
    select
        format_date('%Y Q%Q', from_date) as quarter,
        sum(outstanding) as bad_debt
    from txn
    where type = 'TRANSFERIN'
      and transfer_type = 'p'
      and outstanding > 0
      and from_date >= date('2025-01-01')
    group by quarter
)

select
    quarter,
    bad_debt,
    case when quarter = format_date('%Y Q%Q', current_date()) 
         then true else false end as is_partial
from quarterly
order by quarter