---
name: clean-up
description: Clean up after a merged PR. Proves the PR is merged and nothing would be lost, deletes the clone or worktree this session built it in along with its branches, and fast-forwards the main checkout. Use when the user says "merged, please clean up" or "it's merged, tidy up", on a bare "please clean up" when this session has a PR, a clone or a worktree, and on /clean-up. Not for tidying code, such as "clean up this code" or "clean up this function".
argument-hint: "[PR numbers]"
allowed-tools: Bash(bash ${CLAUDE_SKILL_DIR}/scripts/check.bash *)
---

# Clean Up

Delete only what this conversation shows this session creating, and only after the check script has passed on it.
When a check fails or a command is refused, keep that item, say why, and carry on with the next one.
Never reset, stash, commit, push, move files or switch a branch to make a check pass.

Write every path, branch and commit out in full in each command.
A shell variable or a relative path hides the target from the permission prompt and breaks guards that read git commands.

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

If the state is not `MERGED`, report the PR as still open or closed without merging, and leave its folder and branches alone.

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
4. Run the check with the number of every PR this session built in that folder, open ones included:

   ```
   bash ${CLAUDE_SKILL_DIR}/scripts/check.bash <folder> <PR number> [<PR number> ...]
   ```

Exit 0 means the folder can go.
Any other exit means it stays; show the user the `FAIL` lines and what each one would have lost.

- `pr`: a PR in this folder is not merged.
  If that is the only failure, a merged PR's own branches may still go, with parts 2 and 4 of Step 3.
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
4. **Local branch**, in the main checkout after a worktree is removed, or in a clone that stays because of an open PR.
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

Then say in a few lines what was deleted, what was kept and why.
