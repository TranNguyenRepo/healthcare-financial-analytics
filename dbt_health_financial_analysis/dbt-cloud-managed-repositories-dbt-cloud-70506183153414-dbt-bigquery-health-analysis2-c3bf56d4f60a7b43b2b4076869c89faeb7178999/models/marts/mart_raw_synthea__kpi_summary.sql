
with risk as (
    select * from {{ ref('mart_raw_synthea__patient_risks') }}
),

txn as (
    select * from {{ ref('stg_raw_synthea__claims_transactions') }}
),

-- con số NAIVE (gộp mọi outstanding) — để so sánh, chứng minh rigor
naive_debt as (
    select sum(outstanding) as naive_bad_debt
    from txn
    where outstanding > 0
      and from_date >= date('2025-01-01')   -- CÙNG cửa sổ với true
)

select
    -- bad debt ĐÚNG (đã reconcile qua ledger)
    (select sum(bad_debt) from risk)                    as true_bad_debt,
    -- bad debt NAIVE (chưa reconcile) — cho thấy chênh 3.5x
    (select naive_bad_debt from naive_debt)             as naive_bad_debt,

    (select count(*) from risk)                         as total_patients,
    (select sum(total_charges) from risk)               as total_charges,
    (select sum(total_out_of_pocket) from risk)         as total_out_of_pocket,

    -- nhóm uninsured (pool $72M, 100% tự gánh)
    (select sum(total_out_of_pocket) from risk where is_uninsured) as uninsured_burden,
    (select count(*) from risk where is_uninsured)      as uninsured_patients,

    -- nhóm đòi được (Large debt + Can pay)
    (select sum(bad_debt) from risk
     where action_segment like '1.%')                   as collectable_debt