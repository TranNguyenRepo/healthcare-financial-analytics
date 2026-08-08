with ranked as (
    select
        patient_id,
        bad_debt,
        percent_rank() over (order by bad_debt desc) as pct_rank,
        sum(bad_debt) over () as grand_total
    from {{ ref('mart_raw_synthea__patient_risks') }}
    where bad_debt > 0
),
buckets as (
    select
        case
            when pct_rank <= 0.05 then '(1)Top 5%'
            when pct_rank <= 0.10 then '(2)Top 10%'
            when pct_rank <= 0.20 then '(3)Top 20%'
            when pct_rank <= 0.30 then '(4)Top 30%'
            when pct_rank <= 0.50 then '(5)Top 50%'
            else 'Rest'
        end as tier,
        bad_debt, grand_total
    from ranked
)
-- tính % tích lũy tại mỗi mốc
select
    tier,
    sum(bad_debt) / max(grand_total) as share_of_debt
from buckets
where tier != 'Rest'
group by tier