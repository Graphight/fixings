---
name: clean-up
description: Clean up after a merged PR, or one closed without merging. Proves the PR is merged and nothing would be lost, deletes the clone or worktree this session built it in along with its branches and plan file, fast-forwards the main checkout, saves follow-ups to memory and closes the issues the PR solved. For a dropped PR it shows the commits that would be lost and waits for a yes. Use when the user says "merged, please clean up", "it's merged, tidy up" or "I dropped that PR, clean up", on a bare "please clean up" when this session has a PR, a clone or a worktree, and on /clean-up. Not for tidying code, such as "clean up this code" or "clean up this function".
argument-hint: "[PR numbers] [--dry-run]"
allowed-tools: Bash(bash ${CLAUDE_SKILL_DIR}/scripts/check.bash *)
---

# Clean Up

Delete only what this conversation shows this session creating, and only after the check script has passed on it or the user has said yes to losing it in Step 6.
When a check fails or a command is refused, keep that item, say why, and carry on with the next one.
Never reset, stash, commit, push, move files or switch a branch to make a check pass.

Write every path, branch and commit out in full in each command.
A shell variable or a relative path hides the target from the permission prompt and breaks guards that read git commands.

`--dry-run` is a flag, never a PR number.
If the arguments hold any other flag, stop and say so.

## Dry run

With `--dry-run`, or when the user asks only what would go, run every check and change nothing, on disk or on GitHub.
Follow the steps below, but run only commands that read, plus the two fetches in Steps 2 and 4:

- The fetches stay because the checks are wrong without them.
  They update remote-tracking branches and tags, and never the working tree, a local branch or GitHub.
- Skip `ExitWorktree`, `cd` and every command that stops a process, pushes, removes, deletes, merges, closes or comments, and write no memory note.
- Still run the reading commands that decide those: the check script, `ls-remote`, `gh pr list`, `rev-parse`, `ps`, `--busy`, `rev-list` and `gh issue view`.
- Do not ask about a dropped PR; a yes to a dry run's list is not a yes to delete.

Then report under three headings instead of those in Step 7:

- **Would delete**: each folder, branch, process and plan file that passed.
- **Would keep**: each item and why.
  A dropped PR goes here with what Step 6 would show, saying that it goes only after a yes.
- **Still open**: PRs, issues and follow-ups, saying which issues would be closed and which follow-ups and notes would be written.

End with whether the main checkout would be fast-forwarded and by how many commits, and say that only the fetches ran.

## Step 1: Find what this session made

List from the conversation:

- each PR, with its URL, its branch and the folder it was built in
- each clone and worktree this session created
- each server, watcher or background task this session started, with its PID or task id and its command
- the main checkout: the user's own checkout of the repo, which is never deleted, even when a PR was built in it

A matching name, a nearby path or a recent date does not show who made something.
If the conversation does not show the creation, because it was compacted or for any other reason, list the item for the user and leave it.
If PR numbers were given, clean up only those.
If there is no PR, say so and stop.

A worktree's main checkout is the first line of `git -C <worktree> worktree list`.
A clone's main checkout is the one the conversation names or started in; if there is none, skip Step 4.

Read each PR:

```
gh pr view <PR URL> --json number,state,headRefName,headRefOid,isCrossRepository
```

- `MERGED`: carry on with Step 2.
- `CLOSED`: the PR was dropped without merging.
  Leave it until Step 6, which needs the user's yes.
- Anything else: report the PR as still open, and leave its folder and branches alone.

## Step 2: Prove nothing would be lost

Do this for each folder that holds a merged PR.

1. If the session is inside a worktree, call `ExitWorktree` with `action: "keep"`.
   Never use `"remove"`: it skips these checks, and it is refused for a worktree the session entered but did not create.
   If it reports that no worktree session is active, carry on.
2. Run `cd <main checkout>` as a call of its own, or `cd` to the folder's parent if there is no main checkout, because every command fails once the shell's own folder is gone.
   If git commands outside the worktree are still refused, stop and give the user the remaining commands to run.
3. Refresh the remote branches, so that one deleted on GitHub no longer counts as pushed:

   ```
   git -C <folder> fetch --all --prune --recurse-submodules
   ```

   If the fetch fails, keep the folder.
4. Run the check with the number of every PR this session built in that folder, open and dropped ones included:

   ```
   bash ${CLAUDE_SKILL_DIR}/scripts/check.bash <folder> <PR number> [<PR number> ...]
   ```

Exit 0 means the folder can go.
Any other exit means it stays; show the user the `FAIL` lines and what each one would have lost.

- `pr`: a PR in this folder is not merged.
  If that is the only failure, a merged PR's own branches may still go, with parts 2 and 4 of Step 3.
  If every PR it names is `CLOSED`, the folder waits for Step 6.
- `head`: the folder is not at the PR's last commit.
  It is behind the PR, holds newer commits, or is already back on the default branch.
  Say which, and stop there for this folder.

`note` lines are kept by the main checkout; mention them and carry on.

## Step 3: Delete

1. **Processes** that served only the folders being cleaned up; one that an open PR still uses stays.
   Stop a background task by its task id.
   For a PID, run `ps -p <PID> -o command=` first, and `kill <PID>` only if it still shows the command this session started.
   Never stop anything by name or port.
   If you stopped something, run the Step 2 check again, because it may have written files.
2. **Remote branch.**

   ```
   git -C <folder> ls-remote --symref origin HEAD refs/heads/<headRefName>
   gh pr list --repo <owner>/<repo> --base <headRefName> --state open --json number
   ```

   Keep the branch, and say so, if it is the default branch (the `ref:` line), if its commit is not `headRefOid`, if the PR came from a fork, or if an open PR is based on it, because deleting the branch closes that PR.
   If it is already gone, there is nothing to do.
   Otherwise delete it, only while it is still at that commit:

   ```
   git -C <folder> push --force-with-lease=<headRefName>:<headRefOid> origin --delete <headRefName>
   ```
3. **Folder.**
   For a worktree:

   ```
   git -C <main checkout> worktree remove <folder>
   ```

   Add `--force` only if git answers "working trees containing submodules cannot be moved or removed"; the check has already covered the submodules.
   On any other refusal, keep the worktree.

   For a clone, use the path the check printed after `checking clone`:

   ```
   rm -rf <folder>
   ```
4. **Local branch**, in the main checkout after a worktree is removed, or in a clone that stays because of an open or dropped PR.
   Never delete the default branch.

   ```
   git -C <checkout> rev-parse --verify refs/heads/<headRefName>
   ```

   If the output is exactly `headRefOid`, delete the branch; if not, it holds commits the PR does not, so keep it.

   ```
   git -C <checkout> branch -D <headRefName>
   ```

   `-D` is needed because git does not see a squash-merged branch as merged, and it is safe only after that comparison.
   If git says the branch is checked out, leave it.

## Step 4: Fast-forward the main checkout

Do this once, if any PR was merged.

1. Check that no other session is working there, and leave the checkout as it is unless this exits 0:

   ```
   bash ${CLAUDE_SKILL_DIR}/scripts/check.bash --busy <main checkout>
   ```
2. Run `git -C <main checkout> symbolic-ref --short HEAD`.
   If it is not the default branch, leave the checkout as it is; never switch it.
3. Fast-forward it, and if git refuses, leave it as it is:

   ```
   git -C <main checkout> fetch origin
   git -C <main checkout> merge --ff-only origin/<default branch>
   ```

If the checkout was not moved, count how far behind its default branch is, for the report; fetching does not touch the working tree:

```
git -C <main checkout> fetch origin
git -C <main checkout> rev-list --count <default branch>..origin/<default branch>
```

## Step 5: Tie up the loose ends

Do this for each merged PR, in this order, because the plan file may be the only record of what is left.

1. **Follow-ups.**
   The PR's plan file is `~/.claude/plans/<folder name>-<branch>.md`, with each `/` in the branch written as `-`, plus any other plan file this conversation shows this session writing for that PR.
   Read it, and save every unticked stage, and any other work this conversation left undone, to the project memory folder your instructions name, in the format they give.
   Leave out what git history already records.
   Then read the note back.
   If there is something to save but no memory folder, or the save failed, list the follow-ups in the report instead, and keep the plan file.
2. **Stale notes.**
   Search that memory folder for the PR number, the branch and the folder name.
   Where a note still calls the PR open, or names a deleted folder or branch as live, edit that note; do not add a second one.
3. **Plan files.**
   Other sessions share `~/.claude/plans`, so never use a glob there or guess from a name.
   Keep the plan if its text is about other work or also covers a PR that is still open or was dropped, or if its folder stayed because the fetch, the removal or any check other than another PR's `pr` failed.
   Otherwise look at the plan file and at its sidecar, the same path with `.md` replaced by `.run.jsonl`, if there is one:

   ```
   ls -l <file>
   find -L ~/.claude/plans -maxdepth 1 -samefile <file>
   ```

   `find` lists the file and every symlink to it; delete those with `rm`, each path in full.
   If `ls` shows that the file is itself a symlink, and this conversation does not show this session writing its target, delete only that link.
4. **Issues.**

   ```
   gh pr view <PR URL> --json baseRefName,body,closingIssuesReferences
   gh repo view <owner>/<repo> --json defaultBranchRef --jq .defaultBranchRef.name
   ```

   If the PR was merged into a branch other than the default, its work is not on the default branch yet: close nothing, and list the issues its body says it closes as still open.
   Otherwise read each issue in `closingIssuesReferences` with `gh issue view <issue URL> --json state`, and close the ones still open, in the issue's own repository:

   ```
   gh issue close <n> --repo <owner>/<repo> --comment "Fixed by <PR URL>"
   ```

   Never close an issue that the PR or the conversation only mentions; list it.

## Step 6: Ask about dropped PRs

Do this for each `CLOSED` PR, once everything else is done.

1. Run parts 3 and 4 of Step 2 on its folder.
   Keep the folder, without asking, if the fetch failed, if another PR in it is still open, or if a `FAIL` line is `borrowed` or says that the check itself failed.
2. List the commits that would be lost: the PR's own, then any that never left this machine, naming the last commit of every PR in the folder.

   ```
   gh pr view <PR URL> --json commits --jq '.commits[] | .oid[0:9] + " " + .messageHeadline'
   git -C <folder> log --oneline HEAD --branches --not --remotes <headRefOid> [<headRefOid> ...]
   ```

   `gh` stops at 100 commits; if it prints 100, use `git -C <folder> log --oneline <headRefOid> --not origin/<base branch>` instead.
   In a worktree leave out `--branches`, because the main checkout keeps those.
   For an `unpushed` line about a submodule, run the second command in that submodule, without the PR commits.
   If a list cannot be read, keep the folder.
3. Show the user, for each dropped PR on its own: the folder, branches and processes that would go, both lists of commits, and every other `FAIL` line with all the items under it.
   Then ask whether to delete them, and wait.
   Ask even if the user has already said to clean up a dropped PR, because they had not seen this list.
   If you end your turn to ask, give the Step 7 report for everything else first.
   Only the user's own answer, naming or plainly covering that PR, is a yes; a dismissed, empty or automatic answer is not.
   If nobody can answer, delete nothing, and report the PR under **Kept** with its lists.
4. After a yes, read the PR and run parts 1 and 2 again.
   If anything is there that was not shown, or the PR is no longer `CLOSED` at the same `headRefOid`, show it and ask again.
   Otherwise do parts 1 and 2 of Step 2, then Step 3 with every guard it has.
   The yes stands in for a passing check, and for `worktree remove --force` when the uncommitted files were in what was shown.
5. Correct stale notes, as in part 2 of Step 5.
   Keep the plan file, close no issue, and do not fast-forward the main checkout for a dropped PR.

## Step 7: Report

Three short groups, leaving out an empty one:

- **Deleted**: each folder, branch and process, and each plan file by name.
- **Kept**: each item and why, and how many commits behind the main checkout is if it was not moved.
- **Still open**: PRs, issues and follow-ups, saying which follow-ups were saved to memory.

Also say which issues were closed and which notes were corrected.
