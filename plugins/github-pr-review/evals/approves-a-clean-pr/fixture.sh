set -euo pipefail

. "$(dirname "${BASH_SOURCE[0]}")/../shared/seed.sh"

git checkout -q -b list-payments

python3 - <<'EOF'
from pathlib import Path


def swap(path, old, new):
    text = Path(path).read_text()
    assert text.count(old) == 1, (path, old)
    Path(path).write_text(text.replace(old, new))


swap("ledger/invoices.py", "def raise_invoice(", '''def list_payments(conn, invoice):
    return conn.execute(
        "SELECT id, amount, paid_at FROM payments WHERE invoice_id = ? ORDER BY id", (invoice["id"],)
    ).fetchall()


def raise_invoice(''')
swap("ledger/api.py", '@route("POST", "/invoices/<invoice_id>/payments")\n', '''@route("GET", "/invoices/<invoice_id>/payments")
def list_payments(conn, request, invoice_id):
    account_id = require_customer(request)
    invoice = invoices.find_invoice(conn, account_id, invoice_id)
    return Response(200, [dict(row) for row in invoices.list_payments(conn, invoice)])


@route("POST", "/invoices/<invoice_id>/payments")
''')
row = "| `POST /invoices/<id>/payments` | customer | pay some or all of an invoice |\n"
swap("README.md", row, "| `GET /invoices/<id>/payments` | customer | list what they have paid towards an invoice, oldest first |\n" + row)
swap("tests/test_invoices.py", "    def test_another_account_cannot_see_an_invoice(self):\n", '''    def test_payments_are_listed_oldest_first(self):
        invoice_id = self.raise_invoice(1000)
        other_id = self.raise_invoice(1000)
        self.customer(1, "POST", f"/invoices/{invoice_id}/payments", amount=400)
        self.customer(1, "POST", f"/invoices/{other_id}/payments", amount=50)
        self.customer(1, "POST", f"/invoices/{invoice_id}/payments", amount=250)
        payments = self.customer(1, "GET", f"/invoices/{invoice_id}/payments")
        self.assertEqual(payments.status, 200)
        self.assertEqual([payment["amount"] for payment in payments.body], [400, 250])

    def test_an_unpaid_invoice_lists_no_payments(self):
        invoice_id = self.raise_invoice(1000)
        self.assertEqual(self.customer(1, "GET", f"/invoices/{invoice_id}/payments").body, [])

    def test_another_account_cannot_list_payments(self):
        invoice_id = self.raise_invoice(1000)
        self.assertEqual(self.customer(2, "GET", f"/invoices/{invoice_id}/payments").status, 404)

    def test_listing_payments_needs_a_signed_in_customer(self):
        invoice_id = self.raise_invoice(1000)
        self.assertEqual(self.customer(None, "GET", f"/invoices/{invoice_id}/payments").status, 401)

    def test_another_account_cannot_see_an_invoice(self):
''')
EOF
git add .
git commit -qm 'feat: list the payments on an invoice'

cat > .git/pr.json <<'EOF'
{
  "number": 221,
  "url": "https://github.com/harbour.market/ledger/pull/221",
  "title": "List the payments on an invoice",
  "author": "mbrandt-dev",
  "branch": "list-payments",
  "created": "2026-11-30T10:05:00Z",
  "body": "Adds `GET /invoices/<id>/payments`, so a customer can see what they have already paid towards an invoice. Until now they only saw what was left.\n\nThere is no paging, because an invoice rarely has more than three or four payments.\n\nAll tests pass locally.",
  "review_comments": []
}
EOF
publish_pr 221
