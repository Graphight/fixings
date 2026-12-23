import logging
import sys

from toolshed.db import connect, transaction
from toolshed.jobs import door, feeds, figures, holds, reminders

JOBS = [feeds.load, holds.release, reminders.overdue, reminders.expiring, reminders.come_back, door.write, figures.record]


def run(conn, jobs=JOBS):
    failed = 0
    for job in jobs:
        try:
            with transaction(conn):
                job(conn)
        except Exception:
            logging.exception("%s.%s failed", job.__module__, job.__name__)
            failed += 1
    return failed


if __name__ == "__main__":
    sys.exit(1 if run(connect(sys.argv[1])) else 0)
