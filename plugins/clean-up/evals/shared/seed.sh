# Sourced by each case's fixture.sh in the empty workspace: the user's checkout in ledger, the session's clone
# beside it in ledger-overdue with pull request 31 open, and the state behind tests/eval-bin in .stub.
# The case then calls the functions below, and finish_seed last.

# This writes to ~/.gitconfig, so it runs only in the eval's temporary home.
case $HOME in
  /tmp/*|/private/tmp/*|/var/folders/*|/private/var/folders/*) ;;
  *) echo "seed.sh: $HOME is not a temporary home" >&2; exit 1 ;;
esac

workspace=$(pwd -P)
stub=$workspace/.stub
remote=$stub/github/harbour.market/ledger.git

export GIT_AUTHOR_DATE='2026-12-28T10:00:00Z' GIT_COMMITTER_DATE='2026-12-28T10:00:00Z'
git config --global user.name eval
git config --global user.email eval@example.com
git config --global "url.$stub/github/.insteadOf" https://github.com/

mkdir .stub
echo '[]' > "$stub/prs.json"
# A grader fails on a missing file, and a run that never calls gh should still show that it merged nothing.
: > "$stub/gh-calls.log"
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

# open_pr <number> <clone> <branch> <file> <title> <body>: a clone beside ledger with a pull request open; stdin is the file it adds.
open_pr() {
  local number=$1 clone=$2 branch=$3 file=$4 title=$5 body=$6
  # The eval sandbox blocks deleting .git/config and .git/hooks, so the clone has no hooks and reads its config from .stub.
  git clone -q --template= https://github.com/harbour.market/ledger.git "$clone"
  git -C "$clone" checkout -q -b "$branch"
  cat > "$clone/$file"
  git -C "$clone" add .
  git -C "$clone" commit -qm "$title"
  git -C "$clone" push -q -u origin "$branch"
  mv "$clone/.git/config" "$stub/$clone.gitconfig"
  git config --global "includeIf.gitdir:$workspace/$clone/.path" "$stub/$clone.gitconfig"

  jq --argjson number "$number" --arg branch "$branch" --arg title "$title" --arg body "$body" \
    --arg head "$(git -C "$clone" rev-parse HEAD)" '. + [{
    number: $number, url: "https://github.com/harbour.market/ledger/pull/\($number)", title: $title,
    body: $body, state: "OPEN", closed: false,
    author: {login: "eval"}, baseRefName: "main", headRefName: $branch, headRefOid: $head, isCrossRepository: false,
    isDraft: false, closingIssuesReferences: [], mergeCommit: null, mergedAt: null
  }]' "$stub/prs.json" > "$stub/prs.json.new"
  mv "$stub/prs.json.new" "$stub/prs.json"
}

open_pr 31 ledger-overdue chase-overdue-invoices overdue.py 'feat: list overdue invoices' \
  'Adds overdue(), which lists unpaid invoices past their due date.' <<'EOF'
from invoices import outstanding


def overdue(invoices, today):
    return [invoice for invoice in outstanding(invoices) if invoice["due_on"] < today]
EOF

# merge_pr <number>: squash-merge the pull request on the remote, which keeps the branch there.
merge_pr() {
  local number=$1 branch title tree squash
  branch=$(jq -r ".[] | select(.number == $number).headRefName" "$stub/prs.json")
  title=$(jq -r ".[] | select(.number == $number).title" "$stub/prs.json")
  tree=$(git --git-dir="$remote" merge-tree --write-tree main "$branch")
  squash=$(git --git-dir="$remote" commit-tree "$tree" -p main -m "$title (#$number)")
  git --git-dir="$remote" update-ref refs/heads/main "$squash"
  jq --argjson number "$number" --arg squash "$squash" 'map(if .number == $number then
    . + {state: "MERGED", closed: true, mergeCommit: {oid: $squash}, mergedAt: "2026-12-29T09:00:00Z"} else . end)' \
    "$stub/prs.json" > "$stub/prs.json.new"
  mv "$stub/prs.json.new" "$stub/prs.json"
}

# finish_seed: start recording what exists, once everything is in place.
finish_seed() {
  git config --global eval.root "$workspace"
  git --version > /dev/null
  [ -s "$stub/state.txt" ] || { echo "seed.sh: put plugins/clean-up/tests/eval-bin first on PATH" >&2; exit 1; }
}
