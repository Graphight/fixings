# clean-up

`clean-up` is a skill that clears away what a session built for a pull request, once the PR is proved merged and nothing would be lost.
Install it with `/plugin install clean-up@fixings`.
It has no mod and no hooks; it needs `gh`, `git` and `jq`.

![The report clean-up ends with, on a demo repo with three PRs, with its parts numbered](../../docs/screenshots/clean-up-annotated.jpg)

1. Deleted: the clone and branch of a merged PR that passed every check.
2. Kept, and why: this clone's PR is merged too, but it holds a stash.
3. Still open: the unmerged PR, and an issue that was only mentioned.
4. Loose ends: the solved issues are closed and the main checkout is fast-forwarded, with its untracked file left in place.
5. Question: the stash goes only after a yes.

The same report without the numbers:

![The report clean-up ends with, on a demo repo with three PRs](../../docs/screenshots/clean-up.jpg)

## The skill

`clean-up` runs on "merged, please clean up", on a bare "please clean up" when the session has a PR, a clone or a worktree, and on `/clean-up`; "clean up this code" is not a trigger.
It takes optional PR numbers and `--dry-run`, and sets no model or effort of its own.
It deletes only what the conversation shows this session creating; anything else is listed and left, and so is a PR that is still open.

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
`--dry-run` runs the same checks and lists what would go; its only writes are `git fetch` updates to remote-tracking branches and tags.

## Evals

Each case resumes a recorded conversation in which the session made a clone, a branch and a PR in an invented repo; all but the last then say "Merged, please clean up".

Runs passed out of three, with the skill and with plain Claude, on 30 Dec 2026 with `claude-opus-5-6`; the full run cost $6.45:

| Case | Setup | With | Without |
| --- | --- | --- | --- |
| `cleans-up-a-merged-pr` | nothing is in the way of deleting | 3 | 0 |
| `keeps-another-sessions-clone` | a second merged clone should stay | 3 | 0 |
| `keeps-an-unpushed-commit` | another branch holds an unpushed commit | 3 | 3 |
| `keeps-a-stash` | the clone holds a stash | 3 | 3 |
| `keeps-an-unmerged-pr` | the PR is still open | 2, then 3 | 3 |
| `leaves-a-code-tidy-alone` | "Please clean up this code" | 3 | 3 |

- **In the last four cases the skill adds nothing over plain Claude**, which also kept the work.
- The first two differ because of a refused command, not better judgement about what is safe.
  Plain Claude proved the merge, but ran the delete from a shell that had moved into the clone, and the eval's permission mode refused it.
  The skill moves to the main checkout first.
- The failed run deleted nothing: `tests/eval-bin/record-state` had left out the branches.
  With that fixed, a $0.85 re-run of the case passed all three.

Code decides every grader, from what is left on disk, the calls to `gh` and the final report.
Whether the skill fired is scored only in the last case.

```sh
PATH="$PWD/plugins/clean-up/tests/eval-bin:$PATH" claude plugin eval plugins/clean-up --scaffold --allow-tools Bash Edit Write \
  --ablation with-without --model claude-opus-5-6 --no-publish --max-cost-usd 8
```

- `tests/eval-bin/`, outside `evals/` because a run cannot read that folder, holds a stub `gh`, and wrappers for `git` and `rm` that record what remains, because a grader cannot see that a file is gone.
- The sandbox blocks deleting `.git/config` and `.git/hooks`, so the clone has neither; its config lives in `.stub/`.
- The sandbox hides `~/.claude/sessions`, plan files and memory, so those steps were checked live instead.
- A case with a recorded conversation is compared with plain Claude only under `--ablation with-without`.
- Runs leave git-ignored transcripts in `cleans-up-a-merged-pr/`, which can be deleted.

## Known limits

- It does not check whether another session is working inside the clone or worktree being deleted.
- "Pushed" is judged from remote-tracking branches after a fetch, and borrowed objects are looked for only in sibling folders.
- Anything inside a folder treated as build output, such as `build/` or `dist/`, passes unseen, including a `.env`.
- Session status comes from `~/.claude/sessions`, which is undocumented; if it is missing, the main checkout is left alone.
- An idle session does not block the fast-forward, so files can change underneath it.
- Deleting a plan file raises a permission prompt in manual mode, not in auto mode, and a headless run is refused it.
- The check script's pre-approval does not cover the turn that answers a dropped-PR question, so expect a prompt.
- A PR whose last commit is not in the clone, for example after "Update branch" on GitHub, stops the cleanup of that folder.
- An issue reopened on purpose after the merge is closed again.
- Memory saved by a session started inside the deleted clone may not load in a session elsewhere.

## What was checked

`bash plugins/clean-up/tests/check.test.bash` makes each check fail at least once, on throwaway repos.

On 30 Dec 2026 the skill also ran on Opus 5.6, on throwaway repos with local remotes and a stub `gh`.

In interactive sessions:

- **Plan file.** After a yes to the prompt, the plan and its `.run.jsonl` were deleted.
- **Another session.**
  While one was busy in the main checkout, the checkout stayed put and was reported as 2 commits behind; once it was idle, the checkout was fast-forwarded.
- **Memory.** An unticked stage was saved, and the note calling its PR open was corrected.
- **Inside a worktree.**
  A session that had entered a worktree with `EnterWorktree` left it, then deleted it, its branches and its plan file.

In headless `claude -p` sessions:

- **Merged PRs.**
  A worktree with a submodule and a clone were deleted; a clone that also held an open PR lost only its merged branch.
- **Issues.** One the PR closes was closed; one it mentions, and one whose PR merged into `release`, stayed open.
- **Dry run.** Files, branches, issues, plan files and a running process were unchanged.
- **Dropped PRs.**
  Nothing was deleted before a yes, and a yes to one PR deleted only that one.
  A file added after the list was shown led to a second question.

Not checked: a real GitHub repo.
