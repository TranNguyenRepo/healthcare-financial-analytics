## int_patient_financials
-- Roll-up every cost to patient level (1 row / 1 patient).
-- Rule: coverage_ratio at patient level annually,
-- Not by encounter. Example: coverage=0 does not mean the patient has no insurance.
-- int_patient_financials

with enc as (
    select * from {{ ref('stg_raw_synthea__encounters') }}
    where date(start) >= date('2025-01-01')

),

payers as (
    select * from {{ ref('stg_raw_synthea__payers') }}
),

-- join lấy TÊN payer (encounters chỉ có ID)
enc_named as (
    select
        enc.*,
        payers.payer_name
    from enc
    left join payers on enc.payer_id = payers.payer_id
),

enc_rollup as (
    select
        patient_id,
        count(*)                as encounter_count,
        sum(total_claim_cost)   as total_charges,
        sum(payer_coverage)     as total_covered,
        sum(total_claim_cost) - sum(payer_coverage) as total_out_of_pocket,

        -- has_insurance: có từng đi khám với payer KHÁC 'NO_INSURANCE'
        max(case when payer_name != 'NO_INSURANCE' then 1 else 0 end) as has_insurance_flag
    from enc_named
    group by patient_id
)

select
    patient_id,
    encounter_count,
    total_charges,
    total_covered,
    total_out_of_pocket,
    safe_divide(total_covered, total_charges) as coverage_ratio,
    case when has_insurance_flag = 1 then true else false end as has_insurance
from enc_rollup