from social_dv.config import ROOT, Settings
from social_dv.db import connect, execute_script


def initialize(settings=None):
    settings = settings or Settings()
    with connect(settings) as connection:
        for path in sorted((ROOT / "sql" / "init").glob("*.sql")):
            execute_script(connection, path.read_text(encoding="utf-8"))
        execute_script(
            connection,
            (ROOT / "sql" / "marts" / "views.sql").read_text(encoding="utf-8"),
        )
        connection.commit()
        print("Vertica schemas, Data Vault tables and marts initialized")


if __name__ == "__main__":
    initialize()
