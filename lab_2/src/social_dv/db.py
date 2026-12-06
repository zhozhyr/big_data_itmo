import vertica_python

from social_dv.config import Settings


def connect(settings=None):
    settings = settings or Settings()
    return vertica_python.connect(**settings.connection_info)


def execute_script(connection, sql):
    cursor = connection.cursor()
    for statement in sql.split(";"):
        statement = statement.strip()
        if statement:
            cursor.execute(statement)
