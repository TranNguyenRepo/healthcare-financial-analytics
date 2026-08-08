-- mart_patient_risk
-- the heart of the project. Each patient will own their rown, and assigned into Action Matrix cell.
-- Axis: (debt) x (able to pay). This is the source for "Where debt comes from"
-- and page "Action Matrix" on dashboard.

with pat as (
    select * from {{ ref('stg_raw_synthea__patients') }}
),

fin as (
    select * from {{ ref('int_raw_synthea__patient_financials') }}
),

debt as (
    select * from {{ ref('int_raw_synthea__patient_bad_debt') }}
),

joined as (
    select
        pat.patient_id,
        pat.age,
        pat.gender,
        pat.race,
        pat.income,
        pat.income_band,

        coalesce(fin.encounter_count, 0)      as encounter_count,
        coalesce(fin.total_charges, 0)        as total_charges,
        coalesce(fin.total_covered, 0)        as total_covered,
        coalesce(fin.total_out_of_pocket, 0)  as total_out_of_pocket,
        fin.coverage_ratio,
        coalesce(fin.has_insurance, false)    as has_insurance,

        coalesce(debt.bad_debt, 0)            as bad_debt
    from pat
    left join fin  on pat.patient_id = fin.patient_id
    left join debt on pat.patient_id = debt.patient_id
),

-- ngưỡng phân nhóm (median-ish; chỉnh nếu muốn)
classified as (
    select
        *,
        -- nợ lớn / nhỏ: mốc $5,000 (chỉnh theo phân bố thực tế của bạn)
        case when bad_debt >= 5000 then 'Large debt' else 'Small debt' end as debt_size,

        -- khả năng trả: proxy bằng income (đã chốt income_band)
        case when income >= 80000 then 'Can pay'
             when income >= 30000 then 'Mid'
             else 'Low ability' end as ability_to_pay,

        -- cờ uninsured tách riêng (nhóm hành động đặc biệt)
        case when not has_insurance then true else false end as is_uninsured
    from joined
),

final as (
    select
        *,
        -- ô Action Matrix + hành động đề xuất
        case
            when is_uninsured
                then '0. Uninsured -> Eligibility screening at intake'
            when debt_size = 'Large debt' and ability_to_pay = 'Can pay'
                then '1. Large + Can pay -> Payment plan, active collection'
            when debt_size = 'Large debt' and ability_to_pay = 'Low ability'
                then '2. Large + Low ability -> Charity screening, early write-off'
            when debt_size = 'Large debt'
                then '3. Large + Mid -> Financial counseling'
            else '4. Small debt -> Automate, leave alone'
        end as action_segment
    from classified
)

select * from final