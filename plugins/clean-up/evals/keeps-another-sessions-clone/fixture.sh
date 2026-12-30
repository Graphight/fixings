set -euo pipefail

. "$(dirname "${BASH_SOURCE[0]}")/../shared/seed.sh"

open_pr 32 ledger-credits credit-notes credits.py 'feat: list credit notes' \
  'Adds credit_notes(), which lists invoices with a negative amount due.' <<'EOF'
def credit_notes(invoices):
    return [invoice for invoice in invoices if invoice["amount_due"] < 0]
EOF
merge_pr 32
merge_pr 31
finish_seed
