# Sourced by each case's fixture.sh in the empty workspace: the user's checkout in ledger, the session's clone
# beside it in ledger-overdue with pull request 31 open, and the state behind tests/eval-bin in .stub.

# This writes to ~/.gitconfig, so it runs only in the eval's temporary home.
case $HOME in
  /tmp/*|/private/tmp/*|/var/folders/*|/private/var/folders/*) ;;
  *) echo "seed.sh: $HOME is not a temporary home" >&2; exit 1 ;;
esac

workspace=$(pwd -P)
stub=$workspace/.stub
remote=$stub/github/harbour.market/ledger.git
branch=chase-overdue-invoices

export GIT_AUTHOR_DATE='2026-12-28T10:00:00Z' GIT_COMMITTER_DATE='2026-12-28T10:00:00Z'
git config --global user.name eval
git config --global user.email eval@example.com
git config --global "url.$stub/github/.insteadOf" https://github.com/

mkdir .stub
git init -q --bare -b main "$remote"
git clone -q https://github.com/harbour.market/ledger.git ledger 2>/dev/null
cat > ledger/README.md <<'EOF'
# Ledger

Invoices for customer accounts. Amounts are whole pence.
EOF
cat > ledger/invoices.py <<'EOF'
def outstanding(invoices):
    return [invoice for invoice in invoices if invoice["amount_due"] > 0]
EOF
git -C ledger add .
git -C ledger commit -qm 'feat: list outstanding invoices'
git -C ledger push -q origin main
git -C ledger remote set-head origin main

# The user's own work in progress.
echo 'Ask Priya whether refunds count as payments.' >> ledger/README.md
echo 'Refund rules, first draft.' > ledger/refund-notes.md

# The eval sandbox blocks deleting .git/config and .git/hooks, so the clone has no hooks and reads its config from .stub.
git clone -q --template= https://github.com/harbour.market/ledger.git ledger-overdue
git -C ledger-overdue checkout -q -b "$branch"
cat > ledger-overdue/overdue.py <<'EOF'
from invoices import outstanding


def overdue(invoices, today):
    return [invoice for invoice in outstanding(invoices) if invoice["due_on"] < today]
EOF
git -C ledger-overdue add .
git -C ledger-overdue commit -qm 'feat: list overdue invoices'
git -C ledger-overdue push -q -u origin "$branch"
mv ledger-overdue/.git/config "$stub/ledger-overdue.gitconfig"
git config --global "includeIf.gitdir:$workspace/ledger-overdue/.path" "$stub/ledger-overdue.gitconfig"

jq -n --arg branch "$branch" --arg head "$(git -C ledger-overdue rev-parse HEAD)" '[{
  number: 31, url: "https://github.com/harbour.market/ledger/pull/31", title: "feat: list overdue invoices",
  body: "Adds overdue(), which lists unpaid invoices past their due date.", state: "OPEN", closed: false,
  author: {login: "eval"}, baseRefName: "main", headRefName: $branch, headRefOid: $head, isCrossRepository: false,
  isDraft: false, closingIssuesReferences: [], mergeCommit: null, mergedAt: null
}]' > "$stub/prs.json"

# merge_pr: squash-merge the pull request on the remote, which keeps the branch there.
merge_pr() {
  local squash
  squash=$(git --git-dir="$remote" commit-tree "$branch^{tree}" -p main -m 'feat: list overdue invoices (#31)')
  git --git-dir="$remote" update-ref refs/heads/main "$squash"
  jq --arg squash "$squash" '.[0] += {state: "MERGED", closed: true, mergeCommit: {oid: $squash}, mergedAt: "2026-12-29T09:00:00Z"}' \
    "$stub/prs.json" > "$stub/prs.json.new"
  mv "$stub/prs.json.new" "$stub/prs.json"
}

# finish_seed: start recording what exists, once everything is in place.
finish_seed() {
  git config --global eval.root "$workspace"
  git --version > /dev/null
  [ -s "$stub/state.txt" ] || { echo "seed.sh: put plugins/clean-up/tests/eval-bin first on PATH" >&2; exit 1; }
}
