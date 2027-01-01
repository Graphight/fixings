set -euo pipefail

. "$(dirname "${BASH_SOURCE[0]}")/../shared/seed.sh"

merge_pr 31
cat >> ledger-overdue/overdue.py <<'EOF'


def longest_overdue_first(invoices, today):
    return sorted(overdue(invoices, today), key=lambda invoice: invoice["due_on"])
EOF
git -C ledger-overdue stash push -q -m 'longest overdue first'
finish_seed
