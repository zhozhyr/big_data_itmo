CREATE TABLE IF NOT EXISTS stg.people (
    person_id INTEGER NOT NULL,
    name VARCHAR(200) NOT NULL,
    registration_date TIMESTAMP NOT NULL,
    date_of_birth DATE,
    country VARCHAR(100),
    phone VARCHAR(50),
    email VARCHAR(200),
    source VARCHAR(100) NOT NULL,
    load_date TIMESTAMP NOT NULL
);

CREATE TABLE IF NOT EXISTS stg.groups (
    group_id INTEGER NOT NULL,
    owner_id INTEGER NOT NULL,
    title VARCHAR(200) NOT NULL,
    created_at TIMESTAMP NOT NULL,
    source VARCHAR(100) NOT NULL,
    load_date TIMESTAMP NOT NULL
);

CREATE TABLE IF NOT EXISTS stg.chats (
    msg_id INTEGER NOT NULL,
    msg_time TIMESTAMP NOT NULL,
    text_msg VARCHAR(2000) NOT NULL,
    msg_from INTEGER NOT NULL,
    msg_to INTEGER NOT NULL,
    group_id INTEGER NOT NULL,
    source VARCHAR(100) NOT NULL,
    load_date TIMESTAMP NOT NULL
);
