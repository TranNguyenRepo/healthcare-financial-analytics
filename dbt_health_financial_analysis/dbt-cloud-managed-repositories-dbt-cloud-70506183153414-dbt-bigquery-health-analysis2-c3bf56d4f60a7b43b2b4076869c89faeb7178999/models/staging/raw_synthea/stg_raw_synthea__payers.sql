with
source 
as
(
    select * 
    from {{ source('raw_synthea', 'payers') }}
)
,
rename
as
(
    select 
            id as payer_id,
            name as payer_name,
            ownership,
            amount_covered, 
            amount_uncovered,
            amount_covered/(amount_covered+amount_uncovered) as pct_coverage,
            amount_uncovered/(amount_covered+amount_uncovered) as pct_uncoverage,

            revenue,
            covered_encounters as cnt_encounters,
            uncovered_encounters as non_cnt_encounters
from source)
select * from rename