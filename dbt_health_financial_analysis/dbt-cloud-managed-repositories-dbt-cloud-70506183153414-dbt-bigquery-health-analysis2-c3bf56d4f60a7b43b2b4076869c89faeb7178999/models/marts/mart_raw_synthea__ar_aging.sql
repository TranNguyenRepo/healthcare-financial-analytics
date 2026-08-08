{% set anchor_date = '2026-08-07' %}

with txn as (
    select * from {{ ref('stg_raw_synthea__claims_transactions') }}
),

patient_side as (
    select
        patient_id,
        outstanding,
        date_diff(date('{{ anchor_date }}'), from_date, day) as days_outstanding
    from txn
    where type = 'TRANSFERIN'
      and transfer_type = 'p'
      and outstanding > 0
),

bucketed as (
    select
        case
            when days_outstanding <= 30 then '0-30'
            when days_outstanding <= 60 then '31-60'
            when days_outstanding <= 90 then '61-90'
            else '90+'
        end as aging_bucket,
        outstanding
    from patient_side
)

select
    aging_bucket,
    count(*)          as line_count,
    sum(outstanding)  as total_outstanding
from bucketed
group by aging_bucket
order by aging_bucket