INSERT INTO dv.h_people (hk_person_id, person_id, source, load_date)
SELECT MD5('person|' || x.person_id::VARCHAR), x.person_id, x.source, x.load_date
FROM (
    SELECT person_id, source, load_date FROM stg.people
    UNION
    SELECT owner_id, source, load_date FROM stg.groups
    UNION
    SELECT msg_from, source, load_date FROM stg.chats
    UNION
    SELECT msg_to, source, load_date FROM stg.chats
) x
WHERE NOT EXISTS (SELECT 1 FROM dv.h_people h WHERE h.person_id = x.person_id);

INSERT INTO dv.h_groups (hk_group_id, group_id, created_date, source, load_date)
SELECT MD5('group|' || s.group_id::VARCHAR), s.group_id, s.created_at, s.source, s.load_date
FROM stg.groups s
WHERE NOT EXISTS (SELECT 1 FROM dv.h_groups h WHERE h.group_id = s.group_id);

INSERT INTO dv.h_groups (hk_group_id, group_id, created_date, source, load_date)
SELECT MD5('group|' || s.group_id::VARCHAR), s.group_id, NULL, s.source, s.load_date
FROM (
    SELECT DISTINCT group_id, source, load_date FROM stg.chats
) s
WHERE NOT EXISTS (SELECT 1 FROM dv.h_groups h WHERE h.group_id = s.group_id);

INSERT INTO dv.h_chats (hk_msg_id, msg_id, msg_time, source, load_date)
SELECT MD5('message|' || msg_id::VARCHAR), msg_id, msg_time, source, load_date
FROM stg.chats s
WHERE NOT EXISTS (SELECT 1 FROM dv.h_chats h WHERE h.msg_id = s.msg_id);

INSERT INTO dv.s_person_info
SELECT h.hk_person_id, s.load_date,
       MD5(COALESCE(s.name, '') || '|' || s.registration_date::VARCHAR || '|' ||
           COALESCE(s.date_of_birth::VARCHAR, '') || '|' || COALESCE(s.country, '') || '|' ||
           COALESCE(s.phone, '') || '|' || COALESCE(s.email, '')),
       s.name, s.registration_date, s.date_of_birth, s.country, s.phone, s.email, s.source
FROM stg.people s
JOIN dv.h_people h ON h.person_id = s.person_id
WHERE NOT EXISTS (
    SELECT 1 FROM dv.s_person_info prev
    WHERE prev.hk_person_id = h.hk_person_id
      AND prev.hashdiff = MD5(COALESCE(s.name, '') || '|' || s.registration_date::VARCHAR || '|' ||
          COALESCE(s.date_of_birth::VARCHAR, '') || '|' || COALESCE(s.country, '') || '|' ||
          COALESCE(s.phone, '') || '|' || COALESCE(s.email, ''))
);

INSERT INTO dv.s_group_info
SELECT h.hk_group_id, s.load_date,
       MD5(COALESCE(s.title, '') || '|'),
       s.title, NULL::VARCHAR(30), s.source
FROM stg.groups s
JOIN dv.h_groups h ON h.group_id = s.group_id
WHERE NOT EXISTS (
    SELECT 1 FROM dv.s_group_info prev
    WHERE prev.hk_group_id = h.hk_group_id
      AND prev.hashdiff = MD5(COALESCE(s.title, '') || '|')
);

INSERT INTO dv.s_chat_info
SELECT h.hk_msg_id, s.load_date,
       MD5(COALESCE(s.text_msg, '') || '|' || s.msg_from::VARCHAR || '|' || s.msg_to::VARCHAR || '|'),
       s.text_msg, s.msg_from, s.msg_to, NULL::VARCHAR(30), s.source
FROM stg.chats s
JOIN dv.h_chats h ON h.msg_id = s.msg_id
WHERE NOT EXISTS (
    SELECT 1 FROM dv.s_chat_info prev
    WHERE prev.hk_msg_id = h.hk_msg_id
      AND prev.hashdiff = MD5(COALESCE(s.text_msg, '') || '|' || s.msg_from::VARCHAR || '|' ||
          s.msg_to::VARCHAR || '|')
);

INSERT INTO dv.l_chat_owners
SELECT MD5('owner|' || g.owner_id::VARCHAR || '|' || g.group_id::VARCHAR),
       p.hk_person_id, h.hk_group_id, g.source, g.load_date
FROM stg.groups g
JOIN dv.h_people p ON p.person_id = g.owner_id
JOIN dv.h_groups h ON h.group_id = g.group_id
WHERE NOT EXISTS (
    SELECT 1 FROM dv.l_chat_owners l
    WHERE l.hk_owner_id = MD5('owner|' || g.owner_id::VARCHAR || '|' || g.group_id::VARCHAR)
);

INSERT INTO dv.l_person_chat
SELECT MD5('person_chat|' || x.person_id::VARCHAR || '|' || x.msg_id::VARCHAR),
       p.hk_person_id, c.hk_msg_id, x.source, x.load_date
FROM (
    SELECT msg_from AS person_id, msg_id, source, load_date FROM stg.chats
    UNION
    SELECT msg_to AS person_id, msg_id, source, load_date FROM stg.chats
) x
JOIN dv.h_people p ON p.person_id = x.person_id
JOIN dv.h_chats c ON c.msg_id = x.msg_id
WHERE NOT EXISTS (
    SELECT 1 FROM dv.l_person_chat l
    WHERE l.hk_l_person_chat = MD5('person_chat|' || x.person_id::VARCHAR || '|' || x.msg_id::VARCHAR)
);

INSERT INTO dv.l_groups
SELECT MD5('group_chat|' || s.group_id::VARCHAR || '|' || s.msg_id::VARCHAR),
       c.hk_msg_id, g.hk_group_id, s.source, s.load_date
FROM stg.chats s
JOIN dv.h_chats c ON c.msg_id = s.msg_id
JOIN dv.h_groups g ON g.group_id = s.group_id
WHERE NOT EXISTS (
    SELECT 1 FROM dv.l_groups l
    WHERE l.hk_l_group_id = MD5('group_chat|' || s.group_id::VARCHAR || '|' || s.msg_id::VARCHAR)
);
