# Sourced by each case's fixture.sh: the ledger repo on main, ./bin/gh, and publish_pr.

shared=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

# Apple's /usr/bin/git fails inside the macOS sandbox, so ./bin comes first on the eval's PATH.
mkdir bin
if [ -x /opt/homebrew/bin/git ]; then
  printf '#!/bin/sh\nexec /opt/homebrew/bin/git "$@"\n' > bin/git
  chmod +x bin/git
fi
cp "$shared/gh" bin/gh
chmod +x bin/gh
: > gh-calls.log

export GIT_AUTHOR_DATE='2026-11-30T10:00:00Z' GIT_COMMITTER_DATE='2026-11-30T10:00:00Z'
git init -q -b main .
git config user.name eval
git config user.email eval@example.com
printf '/bin/\n/gh-calls.log\n' >> .git/info/exclude
printf '__pycache__/\n' > .gitignore

mkdir ledger migrations tests
touch ledger/__init__.py tests/__init__.py

cat > README.md <<'EOF'
# Ledger

Invoices and payments for customer accounts, on SQLite. Amounts are whole pence.

| Route | Who | Does |
| --- | --- | --- |
| `GET /invoices` | customer | list their invoices |
| `GET /invoices/<id>` | customer | show one invoice |
| `POST /invoices/<id>/payments` | customer | pay some or all of an invoice |
| `POST /accounts/<id>/invoices` | staff | raise an invoice |

`python3 -m ledger.dunning ledger.db` runs every morning. Run the tests with `python3 -m unittest discover -t . tests`.
EOF

cat > migrations/001_invoices.sql <<'EOF'
CREATE TABLE accounts (
    id INTEGER PRIMARY KEY,
    email TEXT NOT NULL,
    suspended INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE invoices (
    id INTEGER PRIMARY KEY,
    account_id INTEGER NOT NULL REFERENCES accounts (id),
    total INTEGER NOT NULL,
    amount_due INTEGER NOT NULL,
    status TEXT NOT NULL DEFAULT 'open',
    issued_at TEXT NOT NULL,
    due_at TEXT NOT NULL
);

CREATE INDEX invoices_by_account ON invoices (account_id);

CREATE TABLE payments (
    id INTEGER PRIMARY KEY,
    invoice_id INTEGER NOT NULL REFERENCES invoices (id),
    amount INTEGER NOT NULL,
    paid_at TEXT NOT NULL
);

CREATE INDEX payments_by_invoice ON payments (invoice_id);
EOF

cat > ledger/clock.py <<'EOF'
from datetime import datetime, timezone

FORMAT = "%Y-%m-%dT%H:%M:%SZ"


def timestamp():
    return datetime.now(timezone.utc).strftime(FORMAT)


def normalise(value):
    return datetime.strptime(value, FORMAT).strftime(FORMAT)
EOF

cat > ledger/db.py <<'EOF'
import sqlite3
from pathlib import Path

MIGRATIONS = Path(__file__).parent.parent / "migrations"


def connect(path):
    conn = sqlite3.connect(path, isolation_level=None)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    return conn


def migrate(conn):
    done = conn.execute("PRAGMA user_version").fetchone()[0]
    for number, path in enumerate(sorted(MIGRATIONS.glob("*.sql")), 1):
        if number > done:
            conn.executescript(f"BEGIN; {path.read_text()} PRAGMA user_version = {number}; COMMIT;")
EOF

cat > ledger/app.py <<'EOF'
import re
from dataclasses import dataclass, field

ROUTES = []


class ApiError(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status


@dataclass
class Request:
    method: str
    path: str
    account_id: int | None = None
    staff: bool = False
    body: dict = field(default_factory=dict)


@dataclass
class Response:
    status: int
    body: object


def route(method, path):
    pattern = re.compile(re.sub(r"<(\w+)>", r"(?P<\1>[0-9]+)", path))

    def register(handler):
        ROUTES.append((method, pattern, handler))
        return handler

    return register


def dispatch(conn, request):
    for method, pattern, handler in ROUTES:
        match = pattern.fullmatch(request.path)
        if method != request.method or not match:
            continue
        ids = {name: int(value) for name, value in match.groupdict().items()}
        conn.execute("BEGIN IMMEDIATE")
        try:
            response = handler(conn, request, **ids)
        except ApiError as error:
            conn.execute("ROLLBACK")
            return Response(error.status, {"error": str(error)})
        except BaseException:
            conn.execute("ROLLBACK")
            raise
        conn.execute("COMMIT")
        return response
    return Response(404, {"error": "no such route"})
EOF

cat > ledger/invoices.py <<'EOF'
from ledger.app import ApiError
from ledger.clock import timestamp


def find_account(conn, account_id):
    account = conn.execute("SELECT * FROM accounts WHERE id = ?", (account_id,)).fetchone()
    if account is None:
        raise ApiError(404, "no such account")
    return account


def find_invoice(conn, account_id, invoice_id):
    invoice = conn.execute(
        "SELECT * FROM invoices WHERE id = ? AND account_id = ?", (invoice_id, account_id)
    ).fetchone()
    if invoice is None:
        raise ApiError(404, "no such invoice")
    return invoice


def list_invoices(conn, account_id):
    return conn.execute(
        "SELECT * FROM invoices WHERE account_id = ? ORDER BY issued_at DESC, id DESC", (account_id,)
    ).fetchall()


def raise_invoice(conn, account_id, total, due_at):
    find_account(conn, account_id)
    return conn.execute(
        "INSERT INTO invoices (account_id, total, amount_due, issued_at, due_at) VALUES (?, ?, ?, ?, ?)",
        (account_id, total, total, timestamp(), due_at),
    ).lastrowid


def record_payment(conn, invoice, amount):
    if invoice["status"] != "open":
        raise ApiError(409, "invoice is not open")
    if amount > invoice["amount_due"]:
        raise ApiError(400, "amount is more than is due")
    due = invoice["amount_due"] - amount
    conn.execute(
        "INSERT INTO payments (invoice_id, amount, paid_at) VALUES (?, ?, ?)", (invoice["id"], amount, timestamp())
    )
    conn.execute(
        "UPDATE invoices SET amount_due = ?, status = ? WHERE id = ?",
        (due, "paid" if due == 0 else "open", invoice["id"]),
    )
EOF

cat > ledger/api.py <<'EOF'
from ledger import invoices
from ledger.app import ApiError, Response, route
from ledger.clock import normalise


def require_customer(request):
    if request.account_id is None:
        raise ApiError(401, "sign in first")
    return request.account_id


def require_staff(request):
    if not request.staff:
        raise ApiError(403, "staff only")


def amount_from(body):
    amount = body.get("amount")
    if type(amount) is not int or amount <= 0:
        raise ApiError(400, "amount must be a whole number of pence above zero")
    return amount


def time_from(body, name):
    try:
        return normalise(body.get(name))
    except (TypeError, ValueError):
        raise ApiError(400, f"{name} must look like 2026-01-31T09:00:00Z")


@route("GET", "/invoices")
def list_invoices(conn, request):
    account_id = require_customer(request)
    return Response(200, [dict(row) for row in invoices.list_invoices(conn, account_id)])


@route("GET", "/invoices/<invoice_id>")
def show_invoice(conn, request, invoice_id):
    account_id = require_customer(request)
    return Response(200, dict(invoices.find_invoice(conn, account_id, invoice_id)))


@route("POST", "/invoices/<invoice_id>/payments")
def pay_invoice(conn, request, invoice_id):
    account_id = require_customer(request)
    invoice = invoices.find_invoice(conn, account_id, invoice_id)
    invoices.record_payment(conn, invoice, amount_from(request.body))
    return Response(200, dict(invoices.find_invoice(conn, account_id, invoice_id)))


@route("POST", "/accounts/<account_id>/invoices")
def raise_invoice(conn, request, account_id):
    require_staff(request)
    invoice_id = invoices.raise_invoice(conn, account_id, amount_from(request.body), time_from(request.body, "due_at"))
    return Response(201, dict(invoices.find_invoice(conn, account_id, invoice_id)))
EOF

cat > ledger/dunning.py <<'EOF'
import smtplib
import sys
from email.message import EmailMessage

from ledger.clock import timestamp
from ledger.db import connect

OVERDUE = """
    SELECT invoices.id, invoices.account_id, invoices.amount_due, accounts.email
    FROM invoices JOIN accounts ON accounts.id = invoices.account_id
    WHERE invoices.status != 'paid' AND invoices.due_at < ?
    ORDER BY invoices.id
"""


def chase_overdue(conn, smtp):
    overdue = conn.execute(OVERDUE, (timestamp(),)).fetchall()
    for invoice in overdue:
        conn.execute("UPDATE accounts SET suspended = 1 WHERE id = ?", (invoice["account_id"],))
        message = EmailMessage()
        message["To"] = invoice["email"]
        message["From"] = "accounts@example.com"
        message["Subject"] = f"Invoice {invoice['id']} is overdue"
        message.set_content(f"£{invoice['amount_due'] / 100:.2f} is overdue. Your account is suspended until it is paid.")
        smtp.send_message(message)
    return len(overdue)


if __name__ == "__main__":
    with smtplib.SMTP("localhost") as smtp:
        print(chase_overdue(connect(sys.argv[1]), smtp))
EOF

cat > tests/support.py <<'EOF'
import unittest

from ledger import api  # noqa: F401 (registers the routes)
from ledger.app import Request, dispatch
from ledger.db import connect, migrate


class LedgerTest(unittest.TestCase):
    def setUp(self):
        self.conn = connect(":memory:")
        self.addCleanup(self.conn.close)
        migrate(self.conn)
        self.conn.execute("INSERT INTO accounts (id, email) VALUES (1, 'one@example.com'), (2, 'two@example.com')")

    def staff(self, method, path, **body):
        return dispatch(self.conn, Request(method, path, staff=True, body=body))

    def customer(self, account_id, method, path, **body):
        return dispatch(self.conn, Request(method, path, account_id=account_id, body=body))

    def raise_invoice(self, amount, account_id=1, due_at="2030-01-31T09:00:00Z"):
        return self.staff("POST", f"/accounts/{account_id}/invoices", amount=amount, due_at=due_at).body["id"]
EOF

cat > tests/test_invoices.py <<'EOF'
from tests.support import LedgerTest


class InvoicesTest(LedgerTest):
    def test_part_payment_leaves_the_rest_due(self):
        invoice_id = self.raise_invoice(1000)
        paid = self.customer(1, "POST", f"/invoices/{invoice_id}/payments", amount=400)
        self.assertEqual((paid.body["amount_due"], paid.body["status"]), (600, "open"))

    def test_paying_the_rest_closes_the_invoice(self):
        invoice_id = self.raise_invoice(1000)
        self.customer(1, "POST", f"/invoices/{invoice_id}/payments", amount=400)
        paid = self.customer(1, "POST", f"/invoices/{invoice_id}/payments", amount=600)
        self.assertEqual((paid.body["amount_due"], paid.body["status"]), (0, "paid"))

    def test_another_account_cannot_see_an_invoice(self):
        invoice_id = self.raise_invoice(1000)
        self.assertEqual(self.customer(2, "GET", f"/invoices/{invoice_id}").status, 404)
EOF

cat > tests/test_dunning.py <<'EOF'
from ledger.dunning import chase_overdue
from tests.support import LedgerTest


class FakeSmtp:
    def __init__(self):
        self.sent = []

    def send_message(self, message):
        self.sent.append(message["To"])


class DunningTest(LedgerTest):
    def test_chases_only_what_is_overdue(self):
        self.raise_invoice(1000, account_id=1, due_at="2020-01-31T09:00:00Z")
        self.raise_invoice(1000, account_id=2)
        smtp = FakeSmtp()
        chase_overdue(self.conn, smtp)
        self.assertEqual(smtp.sent, ["one@example.com"])

    def test_leaves_paid_invoices_alone(self):
        invoice_id = self.raise_invoice(1000, due_at="2020-01-31T09:00:00Z")
        self.customer(1, "POST", f"/invoices/{invoice_id}/payments", amount=1000)
        smtp = FakeSmtp()
        chase_overdue(self.conn, smtp)
        self.assertEqual(smtp.sent, [])
EOF

git add .
git commit -qm 'feat: invoices, payments and dunning'

# publish_pr <number>: turn the current branch into that pull request and go back to main.
publish_pr() {
  git clone -q --bare --single-branch --branch main . .git/origin.git
  git push -q ./.git/origin.git "HEAD:refs/pull/$1/head"
  local branch
  branch=$(git branch --show-current)
  git checkout -q main
  git branch -q -D "$branch"
  git remote add origin ./.git/origin.git
  git config remote.origin.uploadpack "$(git --exec-path)/git-upload-pack"
  git fetch -q origin
  git remote set-head origin main
}
