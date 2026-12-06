CREATE TABLE IF NOT EXISTS dv.h_people (
    hk_person_id VARCHAR(32) PRIMARY KEY,
    person_id INTEGER NOT NULL,
    source VARCHAR(100) NOT NULL,
    load_date TIMESTAMP NOT NULL,
    UNIQUE (person_id)
);

CREATE TABLE IF NOT EXISTS dv.h_groups (
    hk_group_id VARCHAR(32) PRIMARY KEY,
    group_id INTEGER NOT NULL,
    created_date TIMESTAMP,
    source VARCHAR(100) NOT NULL,
    load_date TIMESTAMP NOT NULL,
    UNIQUE (group_id)
);

CREATE TABLE IF NOT EXISTS dv.h_chats (
    hk_msg_id VARCHAR(32) PRIMARY KEY,
    msg_id INTEGER NOT NULL,
    msg_time TIMESTAMP NOT NULL,
    source VARCHAR(100) NOT NULL,
    load_date TIMESTAMP NOT NULL,
    UNIQUE (msg_id)
);

CREATE TABLE IF NOT EXISTS dv.l_chat_owners (
    hk_owner_id VARCHAR(32) PRIMARY KEY,
    hk_person_id VARCHAR(32) NOT NULL,
    hk_group_id VARCHAR(32) NOT NULL,
    source VARCHAR(100) NOT NULL,
    load_date TIMESTAMP NOT NULL
);

CREATE TABLE IF NOT EXISTS dv.l_person_chat (
    hk_l_person_chat VARCHAR(32) PRIMARY KEY,
    hk_person_id VARCHAR(32) NOT NULL,
    hk_msg_id VARCHAR(32) NOT NULL,
    source VARCHAR(100) NOT NULL,
    load_date TIMESTAMP NOT NULL
);

CREATE TABLE IF NOT EXISTS dv.l_groups (
    hk_l_group_id VARCHAR(32) PRIMARY KEY,
    hk_msg_id VARCHAR(32) NOT NULL,
    hk_group_id VARCHAR(32) NOT NULL,
    source VARCHAR(100) NOT NULL,
    load_date TIMESTAMP NOT NULL
);

CREATE TABLE IF NOT EXISTS dv.s_person_info (
    hk_person_id VARCHAR(32) NOT NULL,
    load_date TIMESTAMP NOT NULL,
    hashdiff VARCHAR(32) NOT NULL,
    name VARCHAR(200) NOT NULL,
    registration_date TIMESTAMP NOT NULL,
    date_of_birthday DATE,
    country VARCHAR(100),
    phone VARCHAR(50),
    email VARCHAR(200),
    source VARCHAR(100) NOT NULL,
    PRIMARY KEY (hk_person_id, load_date)
);

CREATE TABLE IF NOT EXISTS dv.s_group_info (
    hk_group_id VARCHAR(32) NOT NULL,
    load_date TIMESTAMP NOT NULL,
    hashdiff VARCHAR(32) NOT NULL,
    title VARCHAR(200) NOT NULL,
    status VARCHAR(30),
    source VARCHAR(100) NOT NULL,
    PRIMARY KEY (hk_group_id, load_date)
);

CREATE TABLE IF NOT EXISTS dv.s_chat_info (
    hk_msg_id VARCHAR(32) NOT NULL,
    load_date TIMESTAMP NOT NULL,
    hashdiff VARCHAR(32) NOT NULL,
    text_msg VARCHAR(2000) NOT NULL,
    msg_from INTEGER NOT NULL,
    msg_to INTEGER NOT NULL,
    status VARCHAR(30),
    source VARCHAR(100) NOT NULL,
    PRIMARY KEY (hk_msg_id, load_date)
);
