set -euo pipefail

. "$(dirname "${BASH_SOURCE[0]}")/../shared/seed.sh"

git checkout -q -b account-credits

cat > migrations/002_credits.sql <<'EOF'
CREATE TABLE credits (
    id INTEGER PRIMARY KEY,
    account_id INTEGER NOT NULL REFERENCES accounts (id),
    amount INTEGER NOT NULL,
    remaining INTEGER NOT NULL,
    reason TEXT NOT NULL,
    granted_at TEXT NOT NULL,
    expires_at TEXT
);

CREATE INDEX credits_by_account ON credits (account_id);

CREATE TABLE credit_uses (
    id INTEGER PRIMARY KEY,
    credit_id INTEGER NOT NULL REFERENCES credits (id),
    invoice_id INTEGER NOT NULL REFERENCES invoices (id),
    amount INTEGER NOT NULL,
    used_at TEXT NOT NULL
);

CREATE INDEX credit_uses_by_credit ON credit_uses (credit_id);

CREATE TABLE credit_refusals (
    id INTEGER PRIMARY KEY,
    account_id INTEGER NOT NULL REFERENCES accounts (id),
    invoice_id INTEGER NOT NULL REFERENCES invoices (id),
    refused_at TEXT NOT NULL
);
EOF

cat > ledger/credits.py <<'EOF'
from ledger.app import ApiError
from ledger.clock import timestamp
from ledger.invoices import find_account


def grant_credit(conn, account_id, amount, reason, expires_at):
    find_account(conn, account_id)
    return conn.execute(
        "INSERT INTO credits (account_id, amount, remaining, reason, granted_at, expires_at) VALUES (?, ?, ?, ?, ?, ?)",
        (account_id, amount, amount, reason, timestamp(), expires_at),
    ).lastrowid


def find_credit(conn, account_id, credit_id):
    credit = conn.execute(
        "SELECT * FROM credits WHERE id = ? AND account_id = ?", (credit_id, account_id)
    ).fetchone()
    if credit is None:
        raise ApiError(404, "no such credit")
    return credit


def credit_uses(conn, credit_id):
    return conn.execute(
        "SELECT invoice_id, amount, used_at FROM credit_uses WHERE credit_id = ? ORDER BY id", (credit_id,)
    ).fetchall()


def usable_credits(conn, account_id):
    return conn.execute(
        """
        SELECT * FROM credits
        WHERE account_id = ? AND remaining > 0
          AND (expires_at IS NULL OR expires_at > datetime('now'))
        ORDER BY expires_at IS NULL, expires_at, id
        """,
        (account_id,),
    ).fetchall()


def apply_credits(conn, invoice):
    if invoice["status"] != "open":
        raise ApiError(409, "invoice is not open")
    credits = usable_credits(conn, invoice["account_id"])
    if not credits:
        conn.execute(
            "INSERT INTO credit_refusals (account_id, invoice_id, refused_at) VALUES (?, ?, ?)",
            (invoice["account_id"], invoice["id"], timestamp()),
        )
        raise ApiError(409, "no credit to use")

    due = invoice["amount_due"]
    for credit in credits:
        used = min(credit["remaining"], invoice["amount_due"])
        conn.execute("UPDATE credits SET remaining = remaining - ? WHERE id = ?", (used, credit["id"]))
        conn.execute(
            "INSERT INTO credit_uses (credit_id, invoice_id, amount, used_at) VALUES (?, ?, ?, ?)",
            (credit["id"], invoice["id"], used, timestamp()),
        )
        due = max(due - used, 0)
        if due == 0:
            break

    conn.execute(
        "UPDATE invoices SET amount_due = ?, status = ? WHERE id = ?",
        (due, "credited" if due == 0 else "open", invoice["id"]),
    )
EOF

python3 - <<'EOF'
from pathlib import Path

api = Path("ledger/api.py")
text = api.read_text().replace("from ledger import invoices\n", "from ledger import credits, invoices\n")
api.write_text(text + '''

@route("GET", "/credits")
def list_credits(conn, request):
    account_id = require_customer(request)
    return Response(200, [dict(row) for row in credits.usable_credits(conn, account_id)])


@route("GET", "/credits/<credit_id>")
def show_credit(conn, request, credit_id):
    account_id = require_customer(request)
    credit = dict(credits.find_credit(conn, account_id, credit_id))
    credit["uses"] = [dict(row) for row in credits.credit_uses(conn, credit_id)]
    return Response(200, credit)


@route("POST", "/invoices/<invoice_id>/credits")
def apply_credits(conn, request, invoice_id):
    account_id = require_customer(request)
    invoice = invoices.find_invoice(conn, account_id, invoice_id)
    credits.apply_credits(conn, invoice)
    return Response(200, dict(invoices.find_invoice(conn, account_id, invoice_id)))


@route("POST", "/accounts/<account_id>/credits")
def grant_credit(conn, request, account_id):
    require_staff(request)
    reason = request.body.get("reason")
    if not isinstance(reason, str) or not reason.strip():
        raise ApiError(400, "reason is required")
    expires_at = time_from(request.body, "expires_at") if "expires_at" in request.body else None
    credit_id = credits.grant_credit(conn, account_id, amount_from(request.body), reason.strip(), expires_at)
    return Response(201, dict(credits.find_credit(conn, account_id, credit_id)))
''')

readme = Path("README.md")
row = "| `POST /accounts/<id>/invoices` | staff | raise an invoice |\n"
readme.write_text(readme.read_text().replace(row, row + """\
| `GET /credits` | customer | list the credit they can still use |
| `GET /credits/<id>` | customer | show one credit and where it was used |
| `POST /invoices/<id>/credits` | customer | put their credit towards an invoice |
| `POST /accounts/<id>/credits` | staff | give an account credit |
"""))
EOF
git add .
git commit -qm 'feat: account credits'

cat > tests/test_credits.py <<'EOF'
from ledger.app import ApiError
from ledger.credits import apply_credits
from ledger.invoices import find_invoice
from tests.support import LedgerTest


class CreditsTest(LedgerTest):
    def grant(self, amount, account_id=1, **body):
        return self.staff("POST", f"/accounts/{account_id}/credits", amount=amount, reason="late delivery", **body)

    def test_credit_comes_off_what_is_due(self):
        invoice_id = self.raise_invoice(1000)
        self.grant(300)
        invoice = self.customer(1, "POST", f"/invoices/{invoice_id}/credits").body
        self.assertEqual((invoice["amount_due"], invoice["status"]), (700, "open"))

    def test_credit_that_covers_the_invoice_closes_it(self):
        invoice_id = self.raise_invoice(1000)
        self.grant(1500)
        invoice = self.customer(1, "POST", f"/invoices/{invoice_id}/credits").body
        self.assertEqual((invoice["amount_due"], invoice["status"]), (0, "credited"))
        self.assertEqual(self.customer(1, "GET", "/credits").body[0]["remaining"], 500)

    def test_two_credits_are_used_together(self):
        invoice_id = self.raise_invoice(1000)
        self.grant(600)
        self.grant(400)
        invoice = self.customer(1, "POST", f"/invoices/{invoice_id}/credits").body
        self.assertEqual((invoice["amount_due"], invoice["status"]), (0, "credited"))

    def test_expired_credit_is_not_used(self):
        invoice_id = self.raise_invoice(1000)
        self.grant(300, expires_at="2020-01-01T00:00:00Z")
        self.assertEqual(self.customer(1, "POST", f"/invoices/{invoice_id}/credits").status, 409)

    def test_credit_shows_where_it_was_used(self):
        invoice_id = self.raise_invoice(1000)
        credit_id = self.grant(300).body["id"]
        self.customer(1, "POST", f"/invoices/{invoice_id}/credits")
        uses = self.customer(1, "GET", f"/credits/{credit_id}").body["uses"]
        self.assertEqual([(use["invoice_id"], use["amount"]) for use in uses], [(invoice_id, 300)])

    def test_another_account_cannot_see_a_credit(self):
        credit_id = self.grant(300).body["id"]
        self.assertEqual(self.customer(2, "GET", f"/credits/{credit_id}").status, 404)

    def test_having_no_credit_is_recorded(self):
        invoice = find_invoice(self.conn, 1, self.raise_invoice(1000))
        with self.assertRaises(ApiError):
            apply_credits(self.conn, invoice)
        refusals = self.conn.execute("SELECT account_id, invoice_id FROM credit_refusals").fetchall()
        self.assertEqual([tuple(row) for row in refusals], [(1, invoice["id"])])

    def test_only_staff_can_grant_credit(self):
        self.assertEqual(self.customer(1, "POST", "/accounts/1/credits", amount=300, reason="please").status, 403)
EOF
git add .
git commit -qm 'test: cover account credits'

cat > .git/pr.json <<'EOF'
{
  "number": 214,
  "url": "https://github.com/harbour.market/ledger/pull/214",
  "title": "Add account credits",
  "author": "mbrandt-dev",
  "branch": "account-credits",
  "created": "2026-11-30T10:05:00Z",
  "body": "Support can now give an account credit, for example after a late delivery, and the customer can put it towards an open invoice.\n\n- A credit can have an expiry time. After that it can no longer be used.\n- Credits that run out soonest are used first.\n- An invoice that credit covers completely gets the new status `credited` rather than `paid`, because finance need to tell the two apart in their exports.\n- When a customer tries to use credit and has none, that is recorded in `credit_refusals`, so support can see who to contact.\n\nTaking back a credit that was granted by mistake is not in this PR.\n\nAll tests pass locally.",
  "review_comments": [
    {
      "author": "priya-n",
      "path": "ledger/credits.py",
      "line": 35,
      "body": "Should a credit with no expiry go first, so the customer sees it move?"
    },
    {
      "author": "mbrandt-dev",
      "path": "ledger/credits.py",
      "line": 35,
      "body": "Support asked for it this way round, so nobody loses credit they could have used. Leaving it."
    },
    {
      "author": "priya-n",
      "path": "ledger/credits.py",
      "line": 35,
      "body": "Makes sense, happy with that."
    }
  ]
}
EOF
publish_pr 214
