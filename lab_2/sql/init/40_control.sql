CREATE TABLE IF NOT EXISTS control.expected_tasks (
    dag_id VARCHAR(100) NOT NULL,
    task_id VARCHAR(100) NOT NULL,
    expected_cron VARCHAR(100) NOT NULL,
    is_required BOOLEAN NOT NULL,
    description VARCHAR(500),
    PRIMARY KEY (dag_id, task_id)
);

CREATE TABLE IF NOT EXISTS control.task_schedule (
    dag_id VARCHAR(100) NOT NULL,
    task_id VARCHAR(100) NOT NULL,
    cron_expression VARCHAR(100) NOT NULL,
    cron_is_valid BOOLEAN NOT NULL,
    checked_at TIMESTAMP NOT NULL,
    PRIMARY KEY (dag_id, task_id)
);

CREATE TABLE IF NOT EXISTS control.etl_runs (
    run_id VARCHAR(36) PRIMARY KEY,
    dag_id VARCHAR(100) NOT NULL,
    started_at TIMESTAMP NOT NULL,
    finished_at TIMESTAMP,
    status VARCHAR(20) NOT NULL,
    rows_loaded INTEGER,
    error_message VARCHAR(2000)
);

CREATE TABLE IF NOT EXISTS control.etl_task_runs (
    task_run_id VARCHAR(36) PRIMARY KEY,
    run_id VARCHAR(36) NOT NULL,
    dag_id VARCHAR(100) NOT NULL,
    task_id VARCHAR(100) NOT NULL,
    started_at TIMESTAMP NOT NULL,
    finished_at TIMESTAMP,
    status VARCHAR(20) NOT NULL,
    rows_loaded INTEGER,
    error_message VARCHAR(2000)
);
