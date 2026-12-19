import csv
import uuid
from datetime import datetime, timezone

from croniter import croniter

from social_dv.config import ROOT, Settings
from social_dv.db import connect, execute_script


DAG_ID = "social_network_dv_refresh"
TASKS = (
    ("validate_schedule", "Проверка состава задач и CRON-выражения"),
    ("load_staging", "Загрузка CSV в staging-слой"),
    ("load_data_vault", "Инкрементальная загрузка Data Vault"),
)


def now_utc():
    """Возвращает текущее время UTC для записи в Vertica."""
    return datetime.now(timezone.utc).replace(tzinfo=None)


def start_run(settings=None):
    """Регистрирует начало общего запуска загрузки и возвращает его ID."""
    settings = settings or Settings()
    run_id = str(uuid.uuid4())
    with connect(settings) as connection:
        connection.cursor().execute(
            "INSERT INTO control.etl_runs "
            "(run_id, dag_id, started_at, status) VALUES (%s, %s, %s, %s)",
            (run_id, DAG_ID, now_utc(), "running"),
        )
        connection.commit()
    return run_id


def finish_run(run_id, status, rows_loaded=None, error_message=None, settings=None):
    """Сохраняет итоговый статус общего запуска загрузки."""
    settings = settings or Settings()
    with connect(settings) as connection:
        connection.cursor().execute(
            "UPDATE control.etl_runs SET finished_at=%s, status=%s, rows_loaded=%s, "
            "error_message=%s WHERE run_id=%s",
            (now_utc(), status, rows_loaded, error_message, run_id),
        )
        connection.commit()


def _record_task_start(run_id, task_id, settings):
    """Регистрирует начало выполнения отдельной задачи."""
    task_run_id = str(uuid.uuid4())
    with connect(settings) as connection:
        connection.cursor().execute(
            "INSERT INTO control.etl_task_runs "
            "(task_run_id, run_id, dag_id, task_id, started_at, status) "
            "VALUES (%s, %s, %s, %s, %s, %s)",
            (task_run_id, run_id, DAG_ID, task_id, now_utc(), "running"),
        )
        connection.commit()
    return task_run_id


def _record_task_finish(task_run_id, status, rows_loaded, error_message, settings):
    """Сохраняет результат выполнения отдельной задачи."""
    with connect(settings) as connection:
        connection.cursor().execute(
            "UPDATE control.etl_task_runs SET finished_at=%s, status=%s, "
            "rows_loaded=%s, error_message=%s WHERE task_run_id=%s",
            (now_utc(), status, rows_loaded, error_message, task_run_id),
        )
        connection.commit()


def execute_step(run_id, task_id, function, settings=None):
    """Выполняет этап загрузки и записывает его успех или ошибку."""
    settings = settings or Settings()
    task_run_id = _record_task_start(run_id, task_id, settings)
    try:
        rows_loaded = function(settings)
    except Exception as error:
        message = str(error)[:2000]
        _record_task_finish(task_run_id, "failed", None, message, settings)
        finish_run(run_id, "failed", error_message=message, settings=settings)
        raise
    _record_task_finish(task_run_id, "success", rows_loaded, None, settings)
    return rows_loaded


def validate_schedule(settings=None):
    """Проверяет CRON и регистрирует обязательные задачи DAG."""
    settings = settings or Settings()
    schedule_is_valid = croniter.is_valid(settings.schedule)
    checked_at = now_utc()
    with connect(settings) as connection:
        cursor = connection.cursor()
        for task_id, description in TASKS:
            cursor.execute(
                "DELETE FROM control.expected_tasks WHERE dag_id=%s AND task_id=%s",
                (DAG_ID, task_id),
            )
            cursor.execute(
                "INSERT INTO control.expected_tasks "
                "(dag_id, task_id, expected_cron, is_required, description) "
                "VALUES (%s, %s, %s, %s, %s)",
                (DAG_ID, task_id, "0 * * * *", True, description),
            )
            cursor.execute(
                "DELETE FROM control.task_schedule WHERE dag_id=%s AND task_id=%s",
                (DAG_ID, task_id),
            )
            cursor.execute(
                "INSERT INTO control.task_schedule "
                "(dag_id, task_id, cron_expression, cron_is_valid, checked_at) "
                "VALUES (%s, %s, %s, %s, %s)",
                (DAG_ID, task_id, settings.schedule, schedule_is_valid, checked_at),
            )
        connection.commit()
    if not schedule_is_valid:
        raise ValueError(f"Invalid AIRFLOW_SCHEDULE: {settings.schedule}")
    return len(TASKS)


def _read_csv(name):
    """Читает CSV-файл из каталога исходных данных."""
    with (ROOT / "data" / name).open(encoding="utf-8-sig", newline="") as source:
        return list(csv.DictReader(source))


def _timestamp(value):
    """Преобразует строковое значение в дату и время."""
    return datetime.fromisoformat(value)


def _insert_rows(cursor, statement, rows):
    """Последовательно вставляет подготовленные строки в таблицу."""
    for row in rows:
        cursor.execute(statement, row)


def load_staging(settings=None):
    """Загружает текущий снимок CSV-файлов в staging-таблицы."""
    settings = settings or Settings()
    loaded_at = now_utc()
    source = settings.source_system
    people = [
        (
            int(row["id"]),
            row["name"],
            _timestamp(row["registration_date"]),
            row["date_of_birthday"] or None,
            row["country"] or None,
            row["phone"] or None,
            row["e-mail"] or None,
            source,
            loaded_at,
        )
        for row in _read_csv("people.csv")
    ]
    groups = [
        (
            int(row["id"]),
            int(row["owner_id"]),
            row["group_name"],
            _timestamp(row["created_date"]),
            source,
            loaded_at,
        )
        for row in _read_csv("groups.csv")
    ]
    chats = [
        (
            int(row["msg_id"]),
            _timestamp(row["msg_time"]),
            row["text_message"],
            int(row["msg_from"]),
            int(row["msg_to"]),
            int(row["msg_group_id"]),
            source,
            loaded_at,
        )
        for row in _read_csv("chats.csv")
    ]
    with connect(settings) as connection:
        cursor = connection.cursor()
        for table in ("chats", "groups", "people"):
            cursor.execute(f"DELETE FROM stg.{table}")
        _insert_rows(
            cursor,
            "INSERT INTO stg.people "
            "(person_id,name,registration_date,date_of_birth,country,phone,email,source,load_date) "
            "VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)",
            people,
        )
        _insert_rows(
            cursor,
            "INSERT INTO stg.groups "
            "(group_id,owner_id,title,created_at,source,load_date) "
            "VALUES (%s,%s,%s,%s,%s,%s)",
            groups,
        )
        _insert_rows(
            cursor,
            "INSERT INTO stg.chats "
            "(msg_id,msg_time,text_msg,msg_from,msg_to,group_id,source,load_date) "
            "VALUES (%s,%s,%s,%s,%s,%s,%s,%s)",
            chats,
        )
        connection.commit()
    return len(people) + len(groups) + len(chats)


def load_data_vault(settings=None):
    """Переносит данные из staging в таблицы Data Vault."""
    settings = settings or Settings()
    with connect(settings) as connection:
        execute_script(
            connection,
            (ROOT / "sql" / "load" / "data_vault.sql").read_text(encoding="utf-8"),
        )
        cursor = connection.cursor()
        cursor.execute(
            "SELECT (SELECT COUNT(*) FROM dv.h_people) + "
            "(SELECT COUNT(*) FROM dv.h_groups) + "
            "(SELECT COUNT(*) FROM dv.h_chats)"
        )
        total_hubs = cursor.fetchone()[0]
        connection.commit()
    return total_hubs
