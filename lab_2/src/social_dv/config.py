import os
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]


class Settings:
    def __init__(self, values=None):
        self.values = values or os.environ

    @property
    def connection_info(self):
        return {
            "host": self.values.get("VERTICA_HOST", "localhost"),
            "port": int(self.values.get("VERTICA_CONNECT_PORT", "5433")),
            "database": self.values.get("VERTICA_DATABASE", "docker"),
            "user": self.values.get("VERTICA_USER", "dbadmin"),
            "password": self.values.get("VERTICA_PASSWORD", ""),
            "tlsmode": "disable",
            "autocommit": False,
        }

    @property
    def source_system(self):
        return self.values.get("SOURCE_SYSTEM", "social_network_csv")

    @property
    def schedule(self):
        return self.values.get("AIRFLOW_SCHEDULE", "0 * * * *")
