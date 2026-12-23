import sqlite3
import sys
from contextlib import contextmanager
from pathlib import Path

MIGRATIONS = Path(__file__).resolve().parent.parent / "migrations"


def connect(path):
    conn = sqlite3.connect(path, isolation_level=None)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    return conn


@contextmanager
def transaction(conn):
    conn.execute("BEGIN IMMEDIATE")
    try:
        yield conn
    except BaseException:
        conn.execute("ROLLBACK")
        raise
    conn.execute("COMMIT")


def put(conn, table, row):
    """Write one row, keyed by its id."""
    marks = ", ".join("?" for _ in row)
    conn.execute(f"INSERT OR REPLACE INTO {table} ({', '.join(row)}) VALUES ({marks})", tuple(row.values()))


def migrate(conn):
    done = conn.execute("PRAGMA user_version").fetchone()[0]
    for number, script in enumerate(sorted(MIGRATIONS.glob("*.sql")), start=1):
        if number > done:
            conn.executescript(f"BEGIN; {script.read_text()} PRAGMA user_version = {number}; COMMIT;")


if __name__ == "__main__":
    migrate(connect(sys.argv[1]))
