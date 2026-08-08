-- stg_raw_synthea__patients
-- Staging: clean + chuẩn hóa bảng patients. 1 dòng / 1 bệnh nhân.
-- Tạo income_band + age ở đây (định nghĩa MỘT lần, mọi model sau tái dùng).

{% set anchor_date = '2026-08-07' %}

with source as (
    select * from {{ source('raw_synthea', 'patients') }}
),

renamed as (
    select
        Id                                    as patient_id,
        cast(BIRTHDATE as date)               as birth_date,
        cast(DEATHDATE as date)               as death_date,
        GENDER                                as gender,
        RACE                                  as race,
        ETHNICITY                             as ethnicity,
        MARITAL                               as marital_status,
        CITY                                  as city,
        STATE                                 as state,
        COUNTY                                as county,
        ZIP                                   as zip,

        cast(INCOME as numeric)               as income,
        cast(HEALTHCARE_EXPENSES as numeric)  as healthcare_expenses,
        cast(HEALTHCARE_COVERAGE as numeric)  as healthcare_coverage,

        -- tuổi tính tới anchor date (không dùng today)
        date_diff(date('{{ anchor_date }}'), cast(BIRTHDATE as date), year) as age,

        -- income band (mốc đã chốt) — nguồn duy nhất cho ability_to_pay
        case
            when cast(INCOME as numeric) < 25000 then '(1) <25k (near Medicaid)'
            when cast(INCOME as numeric) < 50000 then '(2) 25-50k'
            when cast(INCOME as numeric) < 75000 then '(3) 50-75k'
          
            when cast(INCOME as numeric) < 100000 then '(4) 75-100k(danger zone)'
            else '(5) 100k+'
        end as income_band

    from source
)

select * from renamed