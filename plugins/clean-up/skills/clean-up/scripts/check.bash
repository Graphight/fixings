#!/usr/bin/env bash
# usage: check.bash <clone or linked worktree> <PR number>...
#        check.bash --busy <main checkout>
# Read-only. Exits 0 when every check passed, 1 when one failed, 2 when the checks could not run.
set -u
unset CDPATH $(git rev-parse --local-env-vars)
export GIT_OPTIONAL_LOCKS=0

die() { echo "check.bash: $*" >&2; exit 2; }

failed=0
report() {
  echo "$1  $2"
  [ -z "${3-}" ] || printf '%s\n' "$3" | sed 's/^/        /'
  [ "$1" != FAIL ] || failed=1
}

[ $# -ge 2 ] || die "usage: check.bash <clone or linked worktree> <PR number>... | --busy <main checkout>"
busy_only=
if [ "$1" = --busy ]; then
  [ $# -eq 2 ] || die "--busy takes one folder"
  busy_only=yes
  shift
fi
for pr in "${@:2}"; do
  case $pr in ''|*[!0-9]*) die "'$pr' is not a PR number" ;; esac
done
[ -d "$1" ] || die "no folder at '$1'"
dir=$(git -C "$1" rev-parse --show-toplevel) || die "'$1' is not a readable git checkout"
[ "$dir" -ef "$1" ] || die "'$1' is inside the checkout $dir, not the top of one"

# Session records are undocumented, so anything unexpected in them counts as busy.
check_busy() {
  local sessions=${CLAUDE_CONFIG_DIR:-$HOME/.claude}/sessions record fields pid id cwd status top self='' busy=''
  for record in "$sessions"/*.json; do
    if ! fields=$(jq -er '[.pid, .sessionId, .cwd, .status][] | . // "unknown"' "$record" 2>/dev/null); then
      [ ! -e "$record" ] || busy=$busy"cannot read $record"$'\n'
      continue
    fi
    { read -r pid; read -r id; read -r cwd; read -r status; } <<< "$fields"
    [ "$id" != "${CLAUDE_CODE_SESSION_ID:-none}" ] || { self=yes; continue; }
    [ "$status" != idle ] || continue
    case $pid in
      ''|*[!0-9]*) ;;
      *) case $(LC_ALL=C; kill -0 "$pid" 2>&1) in *'No such process'*) continue ;; esac ;;
    esac
    case $cwd in
      /*)
        if top=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null); then
          [ "$top" -ef "$dir" ] || continue
        else
          case $cwd/ in "$dir"/*) ;; *) continue ;; esac
        fi ;;
    esac
    busy=$busy"session $id is ${status:-unknown} in $cwd"$'\n'
  done
  if [ -n "$busy" ]; then
    report FAIL "busy: another session may be working in $dir" "${busy%?}"
  elif [ -z "$self" ]; then
    report FAIL "busy: this session is not listed in $sessions, so the list cannot be trusted"
  else
    report pass "busy: no other session is working in $dir"
  fi
}

if [ -n "$busy_only" ]; then
  check_busy
  exit "$failed"
fi

git_dir=$(git -C "$dir" rev-parse --absolute-git-dir) || die "cannot read $dir"
common_dir=$(git -C "$dir" rev-parse --path-format=absolute --git-common-dir) || die "cannot read $dir"
submodules=$(git -C "$dir" submodule foreach --quiet --recursive 'pwd -P') || die "cannot list the submodules of $dir"
kind=clone
[ "$git_dir" -ef "$common_dir" ] || kind=worktree

pr_heads=
check_pr() {
  local pr=$1 answer state pr_head
  answer=$(cd "$dir" && gh pr view "$pr" --json state,headRefOid --jq '.state + " " + .headRefOid') ||
    { report FAIL "pr: gh could not read PR #$pr"; return; }
  state=${answer%% *}
  pr_head=${answer#* }
  case $pr_head in ''|*[!0-9a-f]*) ;; *) pr_heads="${pr_heads:+$pr_heads }$pr_head" ;; esac
  if [ "$state" = MERGED ]; then
    report pass "pr: #$pr is MERGED"
  else
    report FAIL "pr: #$pr is ${state:-unknown}, not MERGED"
  fi
}

check_head() {
  local head
  head=$(git -C "$dir" rev-parse --verify --quiet HEAD)
  case " $pr_heads " in
    *" ${head:-unknown} "*) report pass "head: HEAD is the PR's last commit, $head" ;;
    *) report FAIL "head: HEAD is ${head:-unknown}, the PR's last commit is ${pr_heads:-unknown}" ;;
  esac
}

check_files() {
  local repo=$1 where=$2 entries flagged changed='' ignored='' line path
  entries=$(git -C "$repo" status --porcelain --untracked-files=all --ignored=matching --ignore-submodules=none) &&
    flagged=$(git -C "$repo" ls-files -v) || {
    report FAIL "uncommitted$where: git status failed"
    report FAIL "ignored$where: git status failed"
    return
  }

  while IFS= read -r line; do
    path=${line#???}
    path=${path#\"}
    path=${path%\"}
    case $line in
      '') ;;
      '!! '*)
        case /$path in
          */node_modules/|*/__pycache__/|*/.pytest_cache/|*/.mypy_cache/|*/.ruff_cache/|*/.tox/|*/.venv/|*/venv/) ;;
          */.cache/|*/.parcel-cache/|*/.turbo/|*/.next/|*/.nuxt/|*/.gradle/|*/DerivedData/|*.egg-info/) ;;
          */dist/|*/build/|*/target/|*/coverage/|*/.claude-plugin/types/) ;;
          */.DS_Store|*.pyc|*.tsbuildinfo|*/.eslintcache|*/.coverage) ;;
          *) ignored=$ignored$path$'\n' ;;
        esac ;;
      *) changed=$changed$line$'\n' ;;
    esac
  done <<< "$entries"

  # git status never shows edits to assume-unchanged (lower case) or skip-worktree (S) files.
  while IFS= read -r line; do
    case $line in
      [[:lower:]]' '*|'S '*) [ ! -e "$repo/${line#??}" ] || changed="$changed${line#??} (hidden from git status)"$'\n' ;;
    esac
  done <<< "$flagged"

  if [ -z "$changed" ]; then
    report pass "uncommitted$where: none"
  else
    report FAIL "uncommitted$where: files are not committed" "${changed%?}"
  fi
  if [ -z "$ignored" ]; then
    report pass "ignored$where: only caches and build output"
  else
    report FAIL "ignored$where: files git ignores would be lost" "${ignored%?}"
  fi
}

check_history() {
  local repo=$1 where=$2 survives=$3 pushed=$4 stashes branches ref count unpushed=''
  if ! stashes=$(git -C "$repo" stash list); then
    report FAIL "stash$where: git stash list failed"
  elif [ -z "$stashes" ]; then
    report pass "stash$where: none"
  elif [ "$survives" = yes ]; then
    report note "stash$where: kept by the main checkout" "$stashes"
  else
    report FAIL "stash$where: stashes would be lost" "$stashes"
  fi

  branches=$(git -C "$repo" for-each-ref --format='%(refname)' refs/heads) ||
    { report FAIL "unpushed$where: cannot list the branches"; return; }
  for ref in HEAD $branches; do
    count=$(git -C "$repo" rev-list --count "$ref" --not --remotes $pushed) ||
      { report FAIL "unpushed$where: cannot compare $ref with the remote"; return; }
    [ "$count" = 0 ] || unpushed="$unpushed${ref#refs/heads/}: $count"$'\n'
  done
  if [ -z "$unpushed" ]; then
    report pass "unpushed$where: every branch is on the remote or in the PR"
  elif [ "$survives" = yes ]; then
    report note "unpushed$where: commits on no remote, kept by the main checkout" "${unpushed%?}"
  else
    report FAIL "unpushed$where: commits on no remote would be lost" "${unpushed%?}"
  fi
}

check_borrowed() {
  local parent objects worktrees sibling alternates line borrowers='' unreadable=''
  if [ "$kind" = worktree ]; then
    report pass "borrowed: objects belong to the main checkout"
    return
  fi
  parent=$(dirname "$dir")
  objects=$(git -C "$dir" rev-parse --path-format=absolute --git-path objects) &&
    worktrees=$(git -C "$dir" worktree list --porcelain) && [ -r "$parent" ] ||
    { report FAIL "borrowed: cannot look for borrowers"; return; }
  worktrees=$(printf '%s\n' "$worktrees" | sed -n 's/^worktree //p' | tail -n +2)
  [ -z "$worktrees" ] || borrowers=$worktrees$'\n'

  for sibling in "$parent"/*/ "$parent"/.[!.]*/; do
    [ -d "$sibling" ] || continue
    if ! alternates=$(git -C "$sibling" rev-parse --path-format=absolute --git-path objects/info/alternates 2>/dev/null); then
      [ -r "$sibling" ] && [ -x "$sibling" ] && [ ! -e "$sibling/.git" ] || unreadable=$unreadable$sibling$'\n'
      continue
    fi
    [ -e "$alternates" ] || continue
    [ -r "$alternates" ] || { unreadable=$unreadable$sibling$'\n'; continue; }
    while IFS= read -r line || [ -n "$line" ]; do
      case $line in
        ''|'#'*) continue ;;
        /*) ;;
        *) line=${alternates%/info/alternates}/$line ;;
      esac
      [ ! "$line" -ef "$objects" ] || borrowers=$borrowers$sibling$'\n'
    done < "$alternates"
  done

  if [ -n "$borrowers" ]; then
    report FAIL "borrowed: other checkouts read this clone's objects" "${borrowers%?}"
  elif [ -n "$unreadable" ]; then
    report FAIL "borrowed: cannot tell whether these read this clone's objects" "${unreadable%?}"
  else
    report pass "borrowed: no sibling folder reads this clone's objects"
  fi
}

echo "checking $kind $dir"
for pr in "${@:2}"; do check_pr "$pr"; done
check_head
check_files "$dir" ''
if [ "$kind" = worktree ]; then
  check_history "$dir" '' yes "$pr_heads"
else
  check_history "$dir" '' no "$pr_heads"
fi
check_borrowed
# A submodule's stashes and branches go with the folder, even in a worktree.
while IFS= read -r submodule; do
  [ -n "$submodule" ] || continue
  check_files "$submodule" " in ${submodule#"$dir"/}"
  check_history "$submodule" " in ${submodule#"$dir"/}" no ''
done <<< "$submodules"

if [ "$failed" = 0 ]; then
  echo "result: every check passed"
else
  echo "result: do not delete"
fi
exit "$failed"
