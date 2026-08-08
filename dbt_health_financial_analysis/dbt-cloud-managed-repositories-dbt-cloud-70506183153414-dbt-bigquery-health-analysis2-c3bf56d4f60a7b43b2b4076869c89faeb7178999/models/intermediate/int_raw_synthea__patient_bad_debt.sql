{% set anchor_date = '2026-08-07' %}

with txn as (
    select * from {{ ref('stg_raw_synthea__claims_transactions') }}
),

patient_debt as (
    select
        patient_id,
        sum(outstanding) as bad_debt,
        count(*)         as unpaid_line_count,
        min(from_date)   as oldest_unpaid_date
    from txn
    where type = 'TRANSFERIN'          -- khoản được chuyển vào một bên
      and date(from_date) >= date('2025-01-01')   -- chỉ nợ gần đây, giống AR thật
      and transfer_type = 'p'          -- 'p' = chuyển về phía bệnh nhân
      and outstanding > 0              -- còn nợ
      and from_date <= date_sub(date('{{ anchor_date }}'), interval 90 day)  -- aged > 90d
    group by patient_id
)

select * from patient_debt
