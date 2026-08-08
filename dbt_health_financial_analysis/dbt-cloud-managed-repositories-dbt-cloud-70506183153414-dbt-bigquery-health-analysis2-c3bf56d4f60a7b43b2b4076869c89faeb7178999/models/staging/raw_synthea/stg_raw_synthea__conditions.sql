with 
source 
as 
(select * from {{ source('raw_synthea', 'conditions') }})
select * from source