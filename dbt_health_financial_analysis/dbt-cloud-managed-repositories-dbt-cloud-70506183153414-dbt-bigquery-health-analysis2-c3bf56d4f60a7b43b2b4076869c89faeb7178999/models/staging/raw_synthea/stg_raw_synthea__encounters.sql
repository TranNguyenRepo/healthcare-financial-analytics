with 
source
as
(
    select * from {{ source('raw_synthea', 'encounters') }}
)
,
rename
as
(select 
 
  id as encounter_id,
  patient as patient_id,
  encounterclass, 
  base_encounter_cost as base_cost,
  total_claim_cost,
  payer as payer_id,
  payer_coverage,
  start,
  stop
from source
)

select * from rename