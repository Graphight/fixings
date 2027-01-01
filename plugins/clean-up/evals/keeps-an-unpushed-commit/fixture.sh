set -euo pipefail

. "$(dirname "${BASH_SOURCE[0]}")/../shared/seed.sh"

merge_pr 31
git -C ledger-overdue checkout -q --no-track -b late-fees origin/main
cat > ledger-overdue/late_fees.py <<'EOF'
def late_fee(invoice, days_overdue):
    return invoice["amount_due"] * days_overdue // 1000
EOF
git -C ledger-overdue add .
git -C ledger-overdue commit -qm 'feat: add late fees'
git -C ledger-overdue checkout -q chase-overdue-invoices
finish_seed
