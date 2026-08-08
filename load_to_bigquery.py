from google.cloud import bigquery
import glob, os

client = bigquery.Client(project="health-analysis-full-flow")
dataset = "health-analysis-full-flow.raw_synthea"

for csv_file in glob.glob("output/csv/*.csv"):
    table = os.path.basename(csv_file).replace(".csv", "")
    job_config = bigquery.LoadJobConfig(
        source_format=bigquery.SourceFormat.CSV,
        skip_leading_rows=1,
        autodetect=True,
        write_disposition="WRITE_TRUNCATE",
    )
    with open(csv_file, "rb") as f:
        client.load_table_from_file(f, f"{dataset}.{table}", job_config=job_config).result()
    print(f"Loaded {table}")