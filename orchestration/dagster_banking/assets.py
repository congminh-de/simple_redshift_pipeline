import os

import dagster as dg
import redshift_connector
from dagster_dbt import DbtCliResource, dbt_assets

from .project import dbt_project

S3_RAW_PREFIX = "s3://bank-transactions-405898738889-ap-southeast-1-an/raw/banking_transactions/"
IAM_ROLE_ARN = "arn:aws:iam::405898738889:role/redshift-copy-role"


class RedshiftConnection(dg.ConfigurableResource):
    """Đọc connection info từ env var — set bởi scripts/load_redshift_env.sh, không hardcode."""

    def get_connection(self):
        return redshift_connector.connect(
            host=os.environ["DBT_REDSHIFT_HOST"],
            database=os.environ["DBT_REDSHIFT_DBNAME"],
            user=os.environ["DBT_REDSHIFT_USER"],
            password=os.environ["DBT_REDSHIFT_PASSWORD"],
            port=5439,
        )


@dg.asset(
    description="Nạp raw_data.banking_transactions từ S3 qua pattern stage-rồi-swap. "
    "Tự bootstrap bảng đích lần đầu nếu chưa tồn tại (idempotent).",
)
def copy_raw_to_redshift(context: dg.AssetExecutionContext, redshift: RedshiftConnection):
    conn = redshift.get_connection()
    conn.autocommit = True
    cur = conn.cursor()

    cur.execute("CREATE SCHEMA IF NOT EXISTS raw_data;")
    cur.execute("""
        CREATE TABLE IF NOT EXISTS raw_data.banking_transactions (
            transactionid       integer,
            customerid          integer,
            transactiondate     timestamp,
            transactiontype     varchar(50),
            amount              decimal(18,6),
            productcategory     varchar(100),
            productsubcategory  varchar(100),
            branchcity          varchar(100),
            branchlat           decimal(9,6),
            branchlong          decimal(9,6),
            channel             varchar(50),
            currency            varchar(10),
            creditcardfees      decimal(18,6),
            insurancefees       decimal(18,6),
            latepaymentamount   decimal(18,6),
            customerscore       integer,
            monthlyincome       decimal(18,6),
            customersegment     varchar(100),
            recommendedoffer    varchar(200)
        );
    """)

    cur.execute("DROP TABLE IF EXISTS raw_data.banking_transactions_staging;")
    cur.execute("DROP TABLE IF EXISTS raw_data.banking_transactions_old;")

    cur.execute("CREATE TABLE raw_data.banking_transactions_staging (LIKE raw_data.banking_transactions);")
    cur.execute(f"""
        COPY raw_data.banking_transactions_staging
        FROM '{S3_RAW_PREFIX}'
        IAM_ROLE '{IAM_ROLE_ARN}'
        FORMAT AS CSV IGNOREHEADER 1
        DATEFORMAT 'auto';
    """)

    cur.execute("SELECT COUNT(*) FROM raw_data.banking_transactions_staging;")
    staged_rows = cur.fetchone()[0]
    if staged_rows == 0:
        cur.execute("DROP TABLE raw_data.banking_transactions_staging;")
        raise dg.Failure(f"Staged 0 rows từ {S3_RAW_PREFIX} — dừng trước swap, data cũ giữ nguyên.")

    conn.autocommit = False
    try:
        cur.execute("ALTER TABLE raw_data.banking_transactions RENAME TO banking_transactions_old;")
        cur.execute("ALTER TABLE raw_data.banking_transactions_staging RENAME TO banking_transactions;")
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.autocommit = True

    try:
        cur.execute("DROP TABLE IF EXISTS raw_data.banking_transactions_old;")
    except Exception:
        context.log.warning("Không drop được banking_transactions_old — sẽ tự dọn ở lần chạy sau.")

    cur.close()
    conn.close()

    context.add_output_metadata({"row_count": staged_rows})
    return dg.MaterializeResult(metadata={"row_count": staged_rows})


@dbt_assets(manifest=dbt_project.manifest_path)
def dbt_project_assets(context: dg.AssetExecutionContext, dbt: DbtCliResource):
    yield from dbt.cli(["build"], context=context).stream()
