import smtplib
import sys
from email.message import EmailMessage

from toolshed.clock import timestamp
from toolshed.db import connect


def send(conn, smtp):
    for row in conn.execute("SELECT * FROM mail WHERE sent_at IS NULL ORDER BY id").fetchall():
        message = EmailMessage()
        message["From"] = "shed@example.com"
        message["To"] = row["recipient"]
        message["Subject"] = row["subject"]
        message.set_content(row["body"])
        smtp.send_message(message)
        conn.execute("UPDATE mail SET sent_at = ? WHERE id = ?", (timestamp(), row["id"]))


if __name__ == "__main__":
    with smtplib.SMTP("localhost") as smtp:
        send(connect(sys.argv[1]), smtp)
