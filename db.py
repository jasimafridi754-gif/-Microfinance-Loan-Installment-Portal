import os
import pyodbc
from dotenv import load_dotenv

load_dotenv()


def odbc_value(value):
    return "{" + value.replace("}", "}}") + "}"


def get_db_connection():

    server = os.getenv("DB_SERVER")
    driver = os.getenv("DB_DRIVER")
    database = os.getenv("DB_NAME")
    username = os.getenv("DB_USER")
    password = os.getenv("DB_PASSWORD")

    if not all([
        server,
        driver,
        database,
        username,
        password
    ]):
        raise RuntimeError(
            "Database configuration is incomplete."
        )

    connection_string = (
        f"DRIVER={odbc_value(driver)};"
        f"SERVER={odbc_value(server)};"
        f"DATABASE={odbc_value(database)};"
        f"UID={odbc_value(username)};"
        f"PWD={odbc_value(password)};"
        "Encrypt=yes;"
        "TrustServerCertificate=yes;"
    )

    return pyodbc.connect(
        connection_string,
        timeout=10,
        autocommit=False
    )


if __name__ == "__main__":

    connection = None

    try:

        connection = get_db_connection()
        cursor = connection.cursor()

        cursor.execute("""
            SELECT
                DB_NAME(),
                ORIGINAL_LOGIN(),
                USER_NAME(),
                IS_SRVROLEMEMBER('sysadmin'),
                IS_MEMBER('db_owner')
        """)

        result = cursor.fetchone()

        print("DATABASE CONNECTION SUCCESSFUL")
        print("Database:", result[0])
        print("Server Login:", result[1])
        print("Database User:", result[2])
        print("System Administrator:", result[3])
        print("Database Owner:", result[4])

    except Exception as error:

        print("DATABASE CONNECTION FAILED")
        print(error)

    finally:

        if connection is not None:
            connection.close()