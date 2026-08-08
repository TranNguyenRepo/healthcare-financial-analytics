with source as (
    select * from {{ source('raw_synthea', 'claims_transactions') }}
),

renamed as (
    select
        Id                          as transaction_id,
        CLAIMID                     as claim_id,
        PATIENTID                   as patient_id,
        TYPE                        as type,          -- CHARGE/PAYMENT/TRANSFERIN/TRANSFEROUT
        TRANSFERTYPE                as transfer_type, -- p / 1 / 2
        cast(AMOUNT as numeric)     as amount,
        cast(OUTSTANDING as numeric) as outstanding,
        date(FROMDATE)              as from_date,
        date(TODATE)                as to_date
    from source
    where date(FROMDATE) >= date('2025-01-01')
)

select * from renamed