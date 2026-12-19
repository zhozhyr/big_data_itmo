import os
from datetime import datetime, timedelta, timezone

from airflow.sdk import dag, task

from social_dv.config import Settings
from social_dv.load import (
    execute_step,
    finish_run,
    load_data_vault,
    load_staging,
    start_run,
    validate_schedule,
)


@dag(
    dag_id="social_network_dv_refresh",
    start_date=datetime(2026, 1, 1, tzinfo=timezone.utc),
    schedule=os.getenv("AIRFLOW_SCHEDULE", "0 * * * *"),
    catchup=False,
    max_active_runs=1,
    default_args={"retries": 1, "retry_delay": timedelta(seconds=30)},
    tags=["vertica", "data-vault", "social-network"],
)
def social_network_dv_refresh():
    @task(task_id="start_run")
    def begin():
        return start_run(Settings())

    @task(task_id="validate_schedule", do_xcom_push=False)
    def validate(pipeline_run_id):
        execute_step(
            pipeline_run_id, "validate_schedule", validate_schedule, Settings()
        )

    @task(task_id="load_staging", do_xcom_push=False)
    def stage(pipeline_run_id):
        execute_step(pipeline_run_id, "load_staging", load_staging, Settings())

    @task(task_id="load_data_vault", do_xcom_push=False)
    def vault(pipeline_run_id):
        execute_step(pipeline_run_id, "load_data_vault", load_data_vault, Settings())

    @task(task_id="finish_run", do_xcom_push=False)
    def finish(pipeline_run_id):
        finish_run(pipeline_run_id, "success", settings=Settings())

    pipeline_run_id = begin()
    checked = validate(pipeline_run_id)
    staged = stage(pipeline_run_id)
    loaded = vault(pipeline_run_id)
    done = finish(pipeline_run_id)
    checked >> staged >> loaded >> done


social_network_dv_refresh()
