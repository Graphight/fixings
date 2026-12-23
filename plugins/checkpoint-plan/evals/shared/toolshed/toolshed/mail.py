from pathlib import Path

from toolshed.clock import timestamp

TEMPLATES = Path(__file__).resolve().parent / "templates"


def queue(conn, recipient, template, **values):
    subject, body = (TEMPLATES / f"{template}.txt").read_text().format(**values).split("\n\n", 1)
    conn.execute(
        "INSERT INTO mail (recipient, subject, body, queued_at) VALUES (?, ?, ?, ?)",
        (recipient, subject, body, timestamp()),
    )
