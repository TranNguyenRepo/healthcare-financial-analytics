# Healthcare Financial Risk & Utilization Analytics

An end-to-end analytics pipeline that turns synthetic patient claims data into a
revenue-cycle decision tool: **which patient bad debt to chase, which to forgive,
and which to automate.**

**Live dashboard:** https://datastudio.google.com/reporting/aeb03f37-b3da-45c6-8613-d0e237208da5/page/Nav5F

---

## The question

Hospitals write a scary bad-debt number and ask for a collections budget. This
project reframes it: not all bad debt is worth chasing. It sorts aged patient
debt into four collection plays by *recoverability*, not balance size.

## Key findings

- **Read the ledger correctly.** Counting only balances actually transferred to
  the patient and unpaid past 90 days puts real exposure at **$19.2M** — not the
  raw outstanding figure, which overstates by ~3.5x.
- **Debt tracks volume, not the coverage gap.** Well-covered patients still carry
  high balances, because volume of care drives exposure more than any single
  uncovered bill.
- **Burden is flat across income.** Ability to pay — not income alone — is the
  axis that matters for targeting.
- **Debt is diffuse, not concentrated.** The top 5% of debtors hold just 26%, so
  a systematic segmentation beats a case-by-case hit-list.

## The intervention matrix

Aged debt segmented by **debt size × ability to pay**, each cell mapped to one play:

| | Higher ability | Lower ability |
|---|---|---|
| **Large debt** | Collect — payment plans ($5.5M, chase) | Charity screening + early write-off ($3.3M, protect) |
| **Small debt** | Financial counseling ($5.9M, convert) | Automate / de-prioritize ($4.5M, ignore) |

Realistic net recovery on the collectable pool: **~$1.1M** (25% recovery rate,
18% cost-to-collect — industry benchmarks).

---

## Architecture

```
┌──────────────┐   generate    ┌──────────────┐   python load   ┌──────────────┐
│   Synthea    │ ────────────> │  CSV output  │ ──────────────> │   BigQuery   │
│ (synthetic   │   (jar file)  │  (18 tables) │  load_to_       │  raw_synthea │
│  patients)   │               │              │  bigquery.py    │  (raw layer) │
└──────────────┘               └──────────────┘                 └──────┬───────┘
                                                                       │
                                                              dbt (transform)
                                                                       │
                       ┌───────────────────────────────────────────────┤
                       ▼                    ▼                          ▼
                 ┌──────────┐        ┌──────────────┐          ┌────────────┐
                 │ staging  │ ─────> │ intermediate │ ───────> │   marts    │
                 │ (clean,  │        │ (patient-    │          │ (risk      │
                 │  views)  │        │  level roll- │          │  matrix,   │
                 │          │        │  up, ledger) │          │  KPIs,     │
                 └──────────┘        └──────────────┘          │  aging)    │
                                                               └─────┬──────┘
                                                                     │
                                                              ┌──────▼───────┐
                                                              │Looker Studio │
                                                              │ (dashboard)  │
                                                              └──────────────┘
```

![Pipeline](flow_diagram.svg)

## Tree Structure:
```
Healthcare_Analysis_FullStack/     ← this is repo git (git init ở đây)
├── .git/                          
├── .gitignore
├── README.md
├── requirements.txt
├── flow_diagram.md / .svg
├── load_to_bigquery.py
├── Flow.md, KPI.txt
├── dbt/                         
│   ├── dbt_project.yml
│   ├── models/
│   │   ├── staging/
│   │   ├── intermediate/
│   │   └── marts/
│   └── ...
├── output/                        ← bị .gitignore to stop this
└── synthea-with-dependencies.jar  ← bị .gitignore to stop this
```
## Stack

| Layer | Tool |
|---|---|
| Synthetic data | [Synthea](https://synthetichealth.github.io/synthea/) |
| Warehouse | Google BigQuery |
| Transformation | dbt (staging → intermediate → marts) |
| Visualization | Looker Studio |

## dbt models

- **staging** — one cleaned view per raw table (rename, cast, standardize)
- **intermediate**
  - `int_patient_financials` — rolls charges, coverage, out-of-pocket to patient level
  - `int_patient_bad_debt` — ledger-correct aged bad debt (transfer-to-patient, >90 days)
- **marts**
  - `mart_patient_risk` — the intervention matrix (debt size × ability to pay)
  - `mart_kpi_summary` — headline numbers + net recovery
  - `mart_ar_aging` — AR aging buckets
  - `mart_debt_trend` — bad debt by quarter

---

## Reproduce

1. **Generate data** (requires Java 17+):
   ```bash
   java -jar synthea-with-dependencies.jar -p 5000 --exporter.csv.export=true Texas
   ```
   Download the Synthea jar from the
   [releases page](https://github.com/synthetichealth/synthea/releases).

2. **Load to BigQuery**:
   ```bash
   pip install -r requirements.txt
   gcloud auth application-default login
   python load_to_bigquery.py
   ```

3. **Transform**:
   ```bash
   dbt run
   ```

4. **Visualize** — connect Looker Studio to the `mart_*` tables.

---

## Note on the data

Synthea is synthetic — realistic but not real patients, so there are **no privacy
or NDA constraints**. Recovery and cost-to-collect rates are industry benchmarks,
not derived from the data (which has no real collection history). This is a
**framework** to apply to real data, not a claim about a real population.
