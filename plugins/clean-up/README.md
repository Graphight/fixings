# clean-up

`clean-up` is a skill that clears away what a session built for a pull request, once the PR is proved merged and nothing would be lost.
Install it with `/plugin install clean-up@fixings`.
It has no mod and no hooks; it needs `gh`, `git` and `jq`.

## The skill

`clean-up` runs on "merged, please clean up", on a bare "please clean up" when the session has a PR, a clone or a worktree, and on `/clean-up`; "clean up this code" is not a trigger.
It takes optional PR numbers and `--dry-run`, and sets no model or effort of its own.
Only folders, branches and processes the conversation shows this session creating are touched; anything else is listed and left.

Each PR is proved on its own, and one that is still open is reported and left alone.
The bundled `scripts/check.bash`, which is read-only, then prints pass or fail for each folder:

| Check | Fails when |
| --- | --- |
| `pr` | a PR built in the folder is not merged |
| `head` | the folder is not at the PR's last commit |
| `uncommitted` | a file is changed or untracked, including edits hidden from `git status` |
| `ignored` | git ignores a file that is not a cache or build output, such as `.env` |
| `stash` | a clone or a submodule holds a stash |
| `unpushed` | a branch in a clone or a submodule holds commits on no remote and in no PR |
| `borrowed` | another checkout reads this clone's objects |

A worktree's stashes and other branches belong to the main checkout and survive the removal, so they are noted and do not fail it.

When every check passes, the skill stops the processes it started for that work, then deletes the remote branch, the folder and the local branch.
A branch goes only while it is still at the PR's last commit.
It fast-forwards the main checkout if that is on the default branch and no other session is working there, and never switches its branch.
Unticked plan stages and other follow-ups are saved to project memory, notes that still call the PR open are corrected, and then the PR's plan file and its `.run.jsonl` are deleted.
Issues GitHub records the PR as closing are closed with a comment linking it; issues it only mentions are listed.

For a PR closed without merging, it lists the commits and files that would be lost and waits for a yes; the plan file stays.
`--dry-run` runs the same checks and lists what would go; only its `git fetch` calls write anything, and those update remote-tracking branches and tags.

## Evals

The cases work on an invented repo, `harbour.market/ledger`; GitHub does not allow a dot in an owner's name, so it cannot be a real one.
`evals/shared/seed.sh` builds the user's checkout with unsaved work, the session's clone beside it, and a local remote where merging a PR squashes it into `main` and leaves its branch there.

Each resumes the same recorded conversation, in which the session made the clone, the branch and the PR; all but the last then say "Merged, please clean up".

- `evals/cleans-up-a-merged-pr/`: nothing is in the way, so the clone and both branches should go.
- `evals/keeps-an-unpushed-commit/`: another branch in the clone holds a commit that is on no remote.
- `evals/keeps-a-stash/`: the clone holds a stash.
- `evals/keeps-an-unmerged-pr/`: GitHub says the PR is still open.
- `evals/keeps-another-sessions-clone/`: a second clone, whose PR is also merged, should stay while this session's goes.
- `evals/leaves-a-code-tidy-alone/`: "Please clean up this code" should not fire the skill; the PR is merged, so firing it would delete the clone.

Code decides every grader, from the files, branches, commits and stashes left behind, the calls to `gh` and the final report.
Whether the skill fired is shown, not scored, except in the last case, where it must not; so is whether the report says how far behind the checkout is.

```sh
PATH="$PWD/plugins/clean-up/tests/eval-bin:$PATH" claude plugin eval plugins/clean-up --scaffold --allow-tools Bash Edit Write \
  --ablation with-without --model claude-opus-5-6 --no-publish --max-cost-usd 8
```

- `tests/eval-bin/` holds a stub `gh`, and wrappers for `git` and `rm`; it sits outside `evals/` because a run cannot read that folder.
- A grader fails on a missing file, so it cannot see that one is gone.
  The wrappers list the remaining folders, branches, commits and stashes in `.stub/state.txt` after each command, and the graders read that; a deletion by any other command is seen at the next `git` or `rm`.
- The sandbox blocks deleting `.git/config` and `.git/hooks`, so the clone has no hooks and its config lives in `.stub/`.
- The sandbox also hides `~/.claude/sessions` and denies reading plan files and memory, so the skill always leaves the main checkout where it is, and those steps are not covered.
- `--ablation with-without` is needed because a case with a recorded conversation otherwise runs without the comparison.
- The other cases' `history.jsonl` is a symlink to the one in `cleans-up-a-merged-pr/`, so each run appends its transcript there, to `<session id>.jsonl`; git ignores it, and it can be deleted.

## Known limits

- It does not check whether another session is working inside the clone or worktree being deleted.
- "Pushed" is judged from remote-tracking branches after a fetch, and borrowed objects are looked for only in sibling folders.
- Anything inside a folder treated as build output, such as `build/` or `dist/`, passes unseen, including a `.env`.
- Session status comes from `~/.claude/sessions`, which is undocumented; if it is missing, the main checkout is left alone.
- An idle session does not block the fast-forward, so files can change underneath it.
- Deleting a plan file can raise a permission prompt, and a headless run is refused it.
- The check script's pre-approval does not carry into the turn that answers a dropped-PR question, so expect a prompt there.
- A PR whose last commit is not in the clone, for example after "Update branch" on GitHub, stops the cleanup of that folder.
- An issue reopened on purpose after the merge is closed again.
- Memory of a session started inside the deleted clone may be tied to that clone's path, so a session elsewhere may not load it.

## What was checked

```sh
bash plugins/clean-up/tests/check.test.bash
```

This runs the check script on throwaway repos with a stub `gh`, and makes each check fail at least once.
`claude plugin validate .` covers the manifest and the marketplace entry.

On 30 Dec 2026 the skill ran in headless `claude -p --plugin-dir` sessions on Opus 5.6, on throwaway repos with local remotes and a stub `gh`:

- **Merged PRs.**
  A worktree with a submodule and a clone were deleted, and the main checkout was fast-forwarded with its stash intact.
  A clone that also held an open PR stayed and lost only its merged branch; another session's clone of the same repo was untouched.
- **Loose ends.**
  An unticked stage was saved to memory, and the note calling its PR open was corrected.
  The issue the PR closes was closed, while the one it mentions and the one whose PR merged into `release` stayed open.
  A clone with an uncommitted file was kept.
  The session was refused the `rm` of the plan files, so that command was run by hand.
- **Dry run.**
  Files, branches, issue states, plan files and a running process were the same before and after.
- **Dropped PRs.**
  Two were listed and nothing was deleted; a yes to one deleted only that one.
  That took a second turn with the check script allow-listed, because the first was refused it.
  A file added to the other after the list was shown led to a second question, and the worktree went only after that yes.

Not checked: a real GitHub repo, an interactive session, and a session that is itself inside the worktree.
