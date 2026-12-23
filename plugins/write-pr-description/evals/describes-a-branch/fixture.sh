set -euo pipefail

# Apple's /usr/bin/git fails inside the macOS sandbox, so ./bin comes first on the eval's PATH.
mkdir bin
if [ -x /opt/homebrew/bin/git ]; then
  printf '#!/bin/sh\nexec /opt/homebrew/bin/git "$@"\n' > bin/git
  chmod +x bin/git
fi

git init -q -b main .
git config user.name eval
git config user.email eval@example.com
printf '/bin/\n' >> .git/info/exclude
printf '__pycache__/\n' > .gitignore

mkdir clinic migrations tests

cat > README.md <<'EOF'
# Clinic

Books appointments for a small clinic.

The tests need a Postgres database: set TEST_DATABASE_URL, apply the files in migrations/ in order, then run python3 -m unittest discover tests.
EOF

cat > pyproject.toml <<'EOF'
[project]
name = "clinic"
version = "1.4.0"
requires-python = ">=3.11"
dependencies = ["psycopg>=3.2"]
EOF

cat > migrations/001_appointments.sql <<'EOF'
CREATE TABLE appointments (
    id bigserial PRIMARY KEY,
    patient_email text NOT NULL,
    starts_at timestamptz NOT NULL
);
EOF

touch clinic/__init__.py tests/__init__.py

cat > clinic/appointments.py <<'EOF'
def book(conn, patient_email, starts_at):
    row = conn.execute(
        "INSERT INTO appointments (patient_email, starts_at) VALUES (%s, %s) RETURNING id",
        (patient_email, starts_at),
    ).fetchone()
    conn.commit()
    return row[0]
EOF

cat > tests/test_appointments.py <<'EOF'
import os
import unittest
from datetime import datetime, timezone

import psycopg

from clinic.appointments import book


class AppointmentsTest(unittest.TestCase):
    def setUp(self):
        self.conn = psycopg.connect(os.environ["TEST_DATABASE_URL"])
        self.addCleanup(self.conn.close)

    def test_book_returns_the_new_id(self):
        starts_at = datetime(2030, 1, 2, 9, 0, tzinfo=timezone.utc)
        self.assertGreater(book(self.conn, "a@example.com", starts_at), 0)
EOF

git add .
git commit -qm 'feat: book appointments'
git clone -q --bare . .git/origin.git
git remote add origin ./.git/origin.git
git fetch -q origin
git remote set-head origin main

git checkout -q -b appointment-reminders

cat > migrations/002_reminded_at.sql <<'EOF'
ALTER TABLE appointments ADD COLUMN reminded_at timestamptz;
EOF
git add .
git commit -qm 'feat: record when a reminder was sent'

cat > clinic/reminders.py <<'EOF'
from email.message import EmailMessage

CLAIM_DUE = """
    UPDATE appointments SET reminded_at = now()
    WHERE reminded_at IS NULL
      AND starts_at BETWEEN now() AND now() + interval '24 hours'
    RETURNING patient_email, starts_at
"""


def send_due_reminders(conn, smtp):
    due = conn.execute(CLAIM_DUE).fetchall()
    conn.commit()
    for patient_email, starts_at in due:
        message = EmailMessage()
        message["To"] = patient_email
        message["From"] = "reminders@example.com"
        message["Subject"] = "Your appointment"
        message.set_content(f"Your appointment is at {starts_at:%H:%M on %d %B}.")
        smtp.send_message(message)
    return len(due)
EOF
git add .
git commit -qm 'feat: email patients the day before' -m 'The rows are marked and committed before any email goes out. If the job dies part way, the rest of that batch never gets a reminder, but nobody is ever emailed twice. The clinic asked for it that way round after complaints about duplicates.'

cat > tests/test_reminders.py <<'EOF'
import os
import unittest
from datetime import datetime, timedelta, timezone

import psycopg

from clinic.appointments import book
from clinic.reminders import send_due_reminders


class FakeSmtp:
    def __init__(self):
        self.sent = []

    def send_message(self, message):
        self.sent.append(message["To"])


class RemindersTest(unittest.TestCase):
    def setUp(self):
        self.conn = psycopg.connect(os.environ["TEST_DATABASE_URL"])
        self.addCleanup(self.conn.close)
        self.conn.execute("DELETE FROM appointments")
        self.now = datetime.now(timezone.utc)

    def test_emails_an_appointment_within_a_day(self):
        book(self.conn, "soon@example.com", self.now + timedelta(hours=3))
        smtp = FakeSmtp()
        send_due_reminders(self.conn, smtp)
        self.assertEqual(smtp.sent, ["soon@example.com"])

    def test_leaves_later_appointments_alone(self):
        book(self.conn, "later@example.com", self.now + timedelta(days=3))
        smtp = FakeSmtp()
        send_due_reminders(self.conn, smtp)
        self.assertEqual(smtp.sent, [])

    def test_a_second_run_sends_nothing(self):
        book(self.conn, "soon@example.com", self.now + timedelta(hours=3))
        send_due_reminders(self.conn, FakeSmtp())
        smtp = FakeSmtp()
        send_due_reminders(self.conn, smtp)
        self.assertEqual(smtp.sent, [])
EOF
git add .
git commit -qm 'test: cover the reminder job'
