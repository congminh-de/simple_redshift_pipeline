import dagster as dg
from dagster_dbt import DbtCliResource

from .assets import RedshiftConnection, copy_raw_to_redshift, dbt_project_assets
from .project import dbt_project

full_pipeline_job = dg.define_asset_job(
    name="full_pipeline_job",
    selection=dg.AssetSelection.all(),
)

defs = dg.Definitions(
    assets=[copy_raw_to_redshift, dbt_project_assets],
    jobs=[full_pipeline_job],
    resources={
        "dbt": DbtCliResource(project_dir=dbt_project),
        "redshift": RedshiftConnection(),
    },
)
