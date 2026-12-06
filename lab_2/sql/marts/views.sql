CREATE OR REPLACE VIEW dv.v_latest_person_info AS
SELECT hk_person_id, name, registration_date, date_of_birthday, country, phone, email, source, load_date
FROM (
    SELECT s.*, ROW_NUMBER() OVER (PARTITION BY hk_person_id ORDER BY load_date DESC) AS rn
    FROM dv.s_person_info s
) x
WHERE rn = 1;

CREATE OR REPLACE VIEW dv.v_latest_group_info AS
SELECT hk_group_id, title, status, source, load_date
FROM (
    SELECT s.*, ROW_NUMBER() OVER (PARTITION BY hk_group_id ORDER BY load_date DESC) AS rn
    FROM dv.s_group_info s
) x
WHERE rn = 1;

CREATE OR REPLACE VIEW dv.v_latest_chat_info AS
SELECT hk_msg_id, text_msg, msg_from, msg_to, status, source, load_date
FROM (
    SELECT s.*, ROW_NUMBER() OVER (PARTITION BY hk_msg_id ORDER BY load_date DESC) AS rn
    FROM dv.s_chat_info s
) x
WHERE rn = 1;

CREATE OR REPLACE VIEW cdm.dm_group_activity_daily AS
SELECT
    g.group_id,
    gi.title AS group_title,
    c.msg_time::DATE AS activity_date,
    COUNT(*) AS messages_count,
    COUNT(DISTINCT ci.msg_from) AS active_authors_count,
    ROUND(COUNT(*)::NUMERIC / NULLIF(COUNT(DISTINCT ci.msg_from), 0), 2) AS messages_per_active_author,
    ROUND(AVG(LENGTH(ci.text_msg)), 2) AS avg_message_length
FROM dv.l_groups l
JOIN dv.h_groups g ON g.hk_group_id = l.hk_group_id
LEFT JOIN dv.v_latest_group_info gi ON gi.hk_group_id = g.hk_group_id
JOIN dv.h_chats c ON c.hk_msg_id = l.hk_msg_id
JOIN dv.v_latest_chat_info ci ON ci.hk_msg_id = c.hk_msg_id
GROUP BY g.group_id, gi.title, c.msg_time::DATE;

CREATE OR REPLACE VIEW cdm.dm_user_activity_daily AS
SELECT
    p.person_id,
    pi.name AS person_name,
    c.msg_time::DATE AS activity_date,
    SUM(CASE WHEN ci.msg_from = p.person_id THEN 1 ELSE 0 END) AS sent_messages_count,
    SUM(CASE WHEN ci.msg_to = p.person_id THEN 1 ELSE 0 END) AS received_messages_count,
    SUM(CASE WHEN ci.msg_from = p.person_id AND lg.hk_msg_id IS NOT NULL THEN 1 ELSE 0 END) AS sent_group_messages_count,
    SUM(CASE WHEN ci.msg_from = p.person_id AND lg.hk_msg_id IS NULL THEN 1 ELSE 0 END) AS sent_direct_messages_count
FROM dv.l_person_chat l
JOIN dv.h_people p ON p.hk_person_id = l.hk_person_id
LEFT JOIN dv.v_latest_person_info pi ON pi.hk_person_id = p.hk_person_id
JOIN dv.h_chats c ON c.hk_msg_id = l.hk_msg_id
JOIN dv.v_latest_chat_info ci ON ci.hk_msg_id = c.hk_msg_id
LEFT JOIN dv.l_groups lg ON lg.hk_msg_id = c.hk_msg_id
GROUP BY p.person_id, pi.name, c.msg_time::DATE;

CREATE OR REPLACE VIEW cdm.dm_group_summary AS
SELECT
    g.group_id,
    gi.title AS group_title,
    gi.status AS group_status,
    CASE WHEN gi.hk_group_id IS NULL THEN 'inferred_from_chats' ELSE 'from_groups_csv' END AS metadata_source,
    owner.person_id AS owner_person_id,
    owner_info.name AS owner_name,
    COUNT(l.hk_msg_id) AS messages_count,
    COUNT(DISTINCT ci.msg_from) AS unique_authors_count,
    MIN(c.msg_time) AS first_message_at,
    MAX(c.msg_time) AS last_message_at
FROM dv.h_groups g
LEFT JOIN dv.v_latest_group_info gi ON gi.hk_group_id = g.hk_group_id
LEFT JOIN dv.l_chat_owners lo ON lo.hk_group_id = g.hk_group_id
LEFT JOIN dv.h_people owner ON owner.hk_person_id = lo.hk_person_id
LEFT JOIN dv.v_latest_person_info owner_info ON owner_info.hk_person_id = owner.hk_person_id
LEFT JOIN dv.l_groups l ON l.hk_group_id = g.hk_group_id
LEFT JOIN dv.h_chats c ON c.hk_msg_id = l.hk_msg_id
LEFT JOIN dv.v_latest_chat_info ci ON ci.hk_msg_id = c.hk_msg_id
GROUP BY g.group_id, gi.title, gi.status, gi.hk_group_id, owner.person_id, owner_info.name;

CREATE OR REPLACE VIEW cdm.sys_schedule_monitor AS
SELECT
    e.dag_id,
    e.task_id,
    e.description,
    e.expected_cron,
    s.cron_expression AS actual_cron,
    s.cron_is_valid,
    s.checked_at,
    CASE
        WHEN s.task_id IS NULL THEN 'MISSING'
        WHEN NOT s.cron_is_valid THEN 'INVALID_CRON'
        WHEN s.cron_expression <> e.expected_cron THEN 'CRON_MISMATCH'
        ELSE 'OK'
    END AS schedule_status
FROM control.expected_tasks e
LEFT JOIN control.task_schedule s
  ON s.dag_id = e.dag_id AND s.task_id = e.task_id
WHERE e.is_required;

CREATE OR REPLACE VIEW cdm.sys_task_execution_monitor AS
SELECT
    dag_id,
    task_id,
    run_id,
    status,
    started_at,
    finished_at,
    CASE WHEN finished_at IS NULL THEN NULL
         ELSE DATEDIFF('second', started_at, finished_at) END AS duration_seconds,
    rows_loaded,
    error_message
FROM (
    SELECT t.*,
           ROW_NUMBER() OVER (PARTITION BY dag_id, task_id ORDER BY started_at DESC) AS rn
    FROM control.etl_task_runs t
) x
WHERE rn = 1;
