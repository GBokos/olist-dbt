"""Load the Olist CSVs from data/ into the BigQuery raw dataset.

Each CSV becomes one table (prefix "olist_" and suffix "_dataset" removed).
Tables are replaced on every run, so the script is safe to re-run, for example
after the BigQuery sandbox expires the tables (60 days).

Credentials: service account key, from the GOOGLE_APPLICATION_CREDENTIALS
environment variable or, if not set, ~/.dbt/olist-dbt-sa.json.
"""

import os
from pathlib import Path

from google.cloud import bigquery
from google.oauth2 import service_account

PROJECT_ID = "olist-dbt-portfolio"
DATASET_ID = "olist_raw"
LOCATION = "US"
DATA_DIR = Path(__file__).resolve().parent.parent / "data"
DEFAULT_KEYFILE = Path.home() / ".dbt" / "olist-dbt-sa.json"

# Autodetect cannot tell the header from the data when every column is a string,
# and falls back to string_field_0, string_field_1... These tables get an explicit schema.
EXPLICIT_SCHEMAS = {
    "product_category_name_translation": [
        bigquery.SchemaField("product_category_name", "STRING"),
        bigquery.SchemaField("product_category_name_english", "STRING"),
    ],
}


def table_name(csv_path: Path) -> str:
    name = csv_path.stem
    name = name.removeprefix("olist_").removesuffix("_dataset")
    return name


def get_client() -> bigquery.Client:
    keyfile = os.environ.get("GOOGLE_APPLICATION_CREDENTIALS", DEFAULT_KEYFILE)
    credentials = service_account.Credentials.from_service_account_file(keyfile)
    return bigquery.Client(project=PROJECT_ID, credentials=credentials, location=LOCATION)


def main() -> None:
    csv_files = sorted(DATA_DIR.glob("*.csv"))
    if not csv_files:
        raise SystemExit(f"No CSV files found in {DATA_DIR}. Run scripts/download_olist.py first.")

    client = get_client()

    for csv_path in csv_files:
        name = table_name(csv_path)
        table_id = f"{PROJECT_ID}.{DATASET_ID}.{name}"
        schema = EXPLICIT_SCHEMAS.get(name)
        job_config = bigquery.LoadJobConfig(
            source_format=bigquery.SourceFormat.CSV,
            skip_leading_rows=1,
            autodetect=schema is None,
            schema=schema,
            allow_quoted_newlines=True,  # review comments contain line breaks
            write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE,
        )
        with csv_path.open("rb") as f:
            job = client.load_table_from_file(f, table_id, job_config=job_config)
        job.result()
        table = client.get_table(table_id)
        print(f"{table_id:<70} {table.num_rows:>10,} rows")


if __name__ == "__main__":
    main()
