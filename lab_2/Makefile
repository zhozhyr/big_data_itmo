SHELL := /bin/sh

COMPOSE ?= docker compose

.PHONY: build up init load run check query ps logs stop down clean

build:
	$(COMPOSE) build airflow

up:
	$(COMPOSE) up -d --build vertica airflow

init:
	$(COMPOSE) run --rm init

load:
	$(COMPOSE) run --rm load

run: up init load

check: build
	$(COMPOSE) config --quiet
	$(COMPOSE) run --rm --no-deps --entrypoint ruff load check src dags

query:
	$(COMPOSE) exec vertica /opt/vertica/bin/vsql -U $${VERTICA_USER:-dbadmin} -d $${VERTICA_DATABASE:-docker} -c "SELECT * FROM cdm.dm_group_summary ORDER BY group_id;"

ps:
	$(COMPOSE) ps

logs:
	$(COMPOSE) logs --tail=200 airflow

stop:
	$(COMPOSE) stop

down:
	$(COMPOSE) down

clean:
	$(COMPOSE) down -v
