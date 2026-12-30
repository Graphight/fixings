#!/usr/bin/env bash
# usage: check.test.bash
set -u
check=$(cd "$(dirname "$0")/.." && pwd -P)/skills/clean-up/scripts/check.bash
tmp=$(mktemp -d) || exit 1
tmp=$(cd "$tmp" && pwd -P)
trap 'chmod -R u+rwx "$tmp"; rm -rf "$tmp"' EXIT

export GIT_CONFIG_GLOBAL=$tmp/gitconfig GIT_CONFIG_NOSYSTEM=1
git config --global user.name Test
git config --global user.email test@example.com
git config --global init.defaultBranch main
git config --global protocol.file.allow always

mkdir "$tmp/bin"
cat > "$tmp/bin/gh" <<'EOF'
#!/usr/bin/env bash
[ "$1 $2 $3 $4 $5 $6" = "pr view 7 --json state,headRefOid --jq" ] || { echo "stub gh: unexpected $*" >&2; exit 1; }
[ -n "$PR_STATE" ] || { echo "stub gh: no such PR" >&2; exit 1; }
jq -nr --arg state "$PR_STATE" --arg oid "$PR_HEAD" '{state:$state,headRefOid:$oid} | '"$7"
EOF
chmod +x "$tmp/bin/gh"
export PATH=$tmp/bin:$PATH

commit() { echo "$2" > "$1/$2" && git -C "$1" add "$2" && git -C "$1" commit -qm "$2"; }

# A clone whose PR branch was squash-merged and deleted on the remote, so only headRefOid proves it.
new_clone() {
  root=$tmp/$1 clone=$tmp/$1/clone
  git init -q --bare "$root/origin.git"
  git clone -q "$root/origin.git" "$clone" 2>/dev/null
  printf '.env\nnode_modules/\n' > "$clone/.gitignore"
  git -C "$clone" add .gitignore
  commit "$clone" start
  git -C "$clone" push -q origin main
  git -C "$clone" checkout -qb feat
  commit "$clone" feature
  PR_STATE=MERGED PR_HEAD=$(git -C "$clone" rev-parse HEAD)
  export PR_STATE PR_HEAD
}

# The same, built in a linked worktree beside its main checkout.
new_worktree() {
  new_clone "$1"
  main=$clone clone=$root/worktree
  git -C "$main" checkout -q main
  git -C "$main" worktree add -q "$clone" feat
}

failures=0
# expect <name> <exit status> <checks that must fail, in order> <text the output must hold> [arguments]
expect() {
  local name=$1 status=$2 checks=$3 text=$4 out got failed
  shift 4
  [ $# -gt 0 ] || set -- "$clone" 7
  out=$(bash "$check" "$@" 2>&1)
  got=$?
  failed=$(printf '%s\n' "$out" | sed -n 's/^FAIL  \([a-z]*\).*/\1/p' | xargs)
  if [ "$got" = "$status" ] && [ "$failed" = "$checks" ] && [[ $out == *"$text"* ]] &&
    { [ "$status" = 0 ] || [[ $out != *"every check passed"* ]]; }; then
    echo "ok    $name"
  else
    failures=$((failures + 1))
    echo "FAIL  $name: exit $got, failed checks '$failed'"
    printf '%s\n' "$out" | sed 's/^/      /'
  fi
}

new_clone clean
mkdir "$clone/node_modules" && touch "$clone/node_modules/x"
touch -t 200001010000 "$clone/start"
before=$(cd "$root" && find . -type f -exec cksum {} + | sort)
expect "a merged clone with only caches passes" 0 "" "every check passed"
after=$(cd "$root" && find . -type f -exec cksum {} + | sort)
[ "$before" = "$after" ] || { echo "FAIL  the check changed files"; failures=$((failures + 1)); }

PR_STATE=OPEN expect "an open PR" 1 "pr" "is OPEN"
PR_STATE=CLOSED expect "a PR closed without merging" 1 "pr" "is CLOSED"
PR_STATE= expect "a gh failure" 1 "pr head unpushed" "gh could not read"
PR_HEAD= expect "a PR with no head commit" 1 "head unpushed" "unknown"
expect "no arguments" 2 "" "usage" ""
expect "no PR number" 2 "" "usage" "$clone"
expect "an empty PR number" 2 "" "not a PR number" "$clone" ""
expect "a flag as the PR number" 2 "" "not a PR number" "$clone" --web
expect "an empty folder argument" 2 "" "no folder" "" 7
expect "a missing folder" 2 "" "no folder" "$root/none" 7
expect "a folder that is not a checkout" 2 "" "not a readable git checkout" "$root" 7
expect "a folder inside a checkout" 2 "" "not the top" "$clone/node_modules" 7
GIT_DIR=$clone/.git expect "GIT_DIR does not redirect the check" 2 "" "not a readable git checkout" "$root" 7

PR_HEAD=0123456789012345678901234567890123456789 expect "a PR head this clone never fetched" 1 "head unpushed" "cannot compare"
git -C "$clone" checkout -q main
expect "HEAD is not the PR's last commit" 1 "head" "the PR's last commit is $PR_HEAD"

new_clone changed
echo more >> "$clone/feature"
expect "a changed file" 1 "uncommitted" "feature"

new_clone untracked
git -C "$clone" config status.showUntrackedFiles no
mkdir "$clone/notes" && touch "$clone/notes/new"
expect "an untracked file" 1 "uncommitted" "notes/new"

new_clone hidden
git -C "$clone" update-index --skip-worktree feature
echo more >> "$clone/feature"
expect "an edit hidden from git status" 1 "uncommitted" "feature (hidden"

new_clone unreadable
echo broken > "$clone/.git/index"
expect "a repo git cannot read" 2 "" "cannot list the submodules"

new_clone stashed
echo more >> "$clone/feature" && git -C "$clone" stash -q
expect "a stash in a clone" 1 "stash" "stash@{0}"

new_clone unpushed
git -C "$clone" checkout -qb other main && commit "$clone" extra && git -C "$clone" checkout -q feat
expect "an unpushed commit on another branch" 1 "unpushed" "other: 1"
git -C "$clone" push -q origin other
expect "the same commit once pushed" 0 "" "every check passed"

new_clone detached
git -C "$clone" checkout -q --detach && commit "$clone" extra
expect "an unpushed commit on a detached HEAD" 1 "head unpushed" "HEAD: 1"

new_clone ignored
touch "$clone/.env"
mkdir "$clone/my shots" && echo '*.png' >> "$clone/.git/info/exclude" && touch "$clone/my shots/a.png"
expect "an ignored .env" 1 "ignored" ".env"
expect "an ignored screenshot" 1 "ignored" "my shots/a.png"

new_clone borrowed
git clone -q --shared "$clone" "$root/borrower" 2>/dev/null
expect "a sibling clone borrowing objects" 1 "borrowed" "$root/borrower"
echo ../../../clone/.git/objects > "$root/borrower/.git/objects/info/alternates"
expect "a sibling borrowing by a relative path" 1 "borrowed" "$root/borrower"
chmod 000 "$root/borrower/.git"
expect "a sibling that cannot be read" 1 "borrowed" "cannot tell"

new_clone lender
git -C "$clone" worktree add -q "$tmp/elsewhere" main
expect "a clone with a linked worktree" 1 "borrowed" "$tmp/elsewhere"

new_worktree beside
echo more >> "$main/start" && git -C "$main" stash -q
git -C "$main" checkout -qb other && commit "$main" extra
git clone -q --shared "$main" "$root/borrower" 2>/dev/null
expect "a worktree beside a stashed main checkout" 0 "" "note  stash"
expect "a worktree beside an unpushed branch" 0 "" "other: 1"
touch "$clone/new"
expect "an untracked file in a worktree" 1 "uncommitted" "new"

new_worktree submodule
git init -q "$root/library" && commit "$root/library" code
git -C "$clone" submodule --quiet add "$root/library" lib 2>/dev/null
git -C "$clone" commit -qm "add lib"
PR_HEAD=$(git -C "$clone" rev-parse HEAD)
expect "a clean submodule" 0 "" "stash in lib: none"
echo more >> "$clone/lib/code" && git -C "$clone/lib" stash -q
expect "a stash in a worktree's submodule" 1 "stash" "stash in lib"

[ "$failures" = 0 ] || { echo "$failures failed"; exit 1; }
echo "all passed"
