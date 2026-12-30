# github-pr-review

`github-pr-review` is a skill that reviews a GitHub pull request into a structured, line-referenced report, and a mod that draws the pull request, its checks and the review's progress in the `/github-pr-review-panel` side panel.
Install it with `/plugin install github-pr-review@fixings`.
It needs `gh` and `jq` on the PATH.

## What you're looking at

![The github-pr-review panel three minutes into a review, with its parts numbered](../../docs/screenshots/github-pr-review-annotated.jpg)

1. **Title row.**
   `review · <repo>` while a review sidecar is followed and `pr · <repo>` otherwise, with `/github-pr-review-panel` at the right edge.
   With no pull request and no review it reads `no pull request on this branch`.
2. **Pull request.**
   `#<number>` in the fill colour and the title in bold, truncated at the row's end.
   A `CHECKS` row follows when the PR has checks; fixings has no CI, so #6 shows none.
3. **Review steps.**
   The six-row spine; here `prove tests` and `verify` are skipped (`–`) and `cull` is running at `0 of 1 back`.
4. **Findings.**
   One row per finding not yet cut; here three are proving.

The same panel without the numbers:

![The github-pr-review panel three minutes into a review](../../docs/screenshots/github-pr-review.jpg)

The finished review folds to one row, and the report follows in the chat:

![The finished review: APPROVED, one kept and two cut, and the report's test-coverage line](../../docs/screenshots/github-pr-review-done.jpg)

The demo recorder in `tools/demo/github-pr-review/` replays a hand-made sidecar into the panel, shown at 2× speed:

![The github-pr-review panel filling from a hand-made sidecar to a COMMENT verdict](../../docs/screenshots/github-pr-review-demo.gif)

## The skill

`github-pr-review` (model `opus`) fetches a pull request, raises candidate findings, verifies each one against the code, culls what does not hold up, and writes a report of what is left, each finding with a tier (`BLOCKING`, `IMPORTANT`, `SUGGESTION`, `NIT` or `QUESTION`) and a `path:line`.
Suggested comments are fenced with the `markdown` tag.

On your own pull request the review is a self-review: it is harder on the change, and it always sweeps for slop, which is dead code, duplication, comments that restate the code, tests that cannot fail and padded prose.
One read-only sub-agent does the sweep against the repo's own `AGENTS.md`, `CLAUDE.md` and `CONTRIBUTING.md`, its items go through the same cull as every other low-tier finding, and a `Slop sweep:` line in the report says how many were kept.
A pull request is yours when its author is the login `gh api user` prints.

`/github-pr-review --handoff <url>` also sends the verdict and the numbered findings to the live Claude Code session that wrote the pull request.
It is off unless you ask for it, and works only on your own pull request.
The session is matched by its transcript, which has to show it opening the pull request or committing to the head branch; its name and folder prove nothing.
When none matches, or more than one does, nothing is sent and the report names the candidates.
It posts nothing to GitHub.

It writes a sidecar of JSON lines as it goes, which is what the panel draws.

When the PR adds or changes tests, the skill hands them to the `prove-tests` skill for a mutation check; install it with `/plugin install prove-tests@fixings`, and its `max_tests` option sets how many tests it checks.
Without `prove-tests` in the session's skill list the step is skipped, no `prove` line is written, and the report prints `Test coverage: not mutation-checked (prove-tests not installed)`.

## The panel

`/github-pr-review-panel` opens a side panel that requests 60 columns; it needs the fullscreen TUI, as an inline session has no room for it.
`CHECKS` counts the passed (`✓`), pending (`●`) and failed (`✗`) checks, leaves a count of zero off, and names the failed checks in red and then the pending ones, or reads `all passed`; a cancelled check counts as failed, and the row is left out when `gh` fails, prints no array or reports no checks.
`REVIEW` is a spine of six rows, `fetch`, `analyse`, `prove tests`, `verify`, `cull` and `report`, each with a mark and its elapsed time: `✓` for a finished step, `●` in the fill colour and a bold name for the running one, a dim `○` for a pending one, and a dim `–` for a step skipped because a later step has started without it.
The `analyse` row reads `n candidates` from the findings raised before the next step, the `prove tests` row reads `n mutants`, and a running step with a sub-agent out reads `n of m back`.
Once a `done` line is read, the block folds to one row: `REVIEW`, a `✓`, the verdict in bold (green for `APPROVED`, yellow for `COMMENT`, red for `CHANGES REQUESTED`) and the total time at the right edge.
`FINDINGS` has a title row that counts `n kept`, `n proving` and `n cut`, then one row per finding that has not been cut, ordered by tier and then by path.
A finding with no verdict is dim, under a `proving` tag; a kept one is at full strength under its tier, with `BLOCKING` in red and `IMPORTANT` in yellow.
Each row's `file:line  claim` text is a Button, with the digits `1` to `9` as hotkeys on the first nine rows and no hotkey from the tenth.
A click on it, or the digit while the panel holds the keyboard, opens rows under it with the full `path:line` (truncated at its start), the claim wrapped to three rows, and for a kept finding the verdict's `why` behind a green `✓`; the same press closes them, and one finding is open at a time.
`MUTANTS` counts the mutants `killed`, `wrong reason` and `survived`, and is left out until a `mutant` line is read.
On Desktop the panel draws the title block with the PR number, then `CHECKS` as coloured chips; `REVIEW` is one SVG timeline scaled to the panel, `FINDINGS` are Button rows with a tier chip, and `MUTANTS` are a bar sized by count.

The panel opens by itself in two cases: a main-loop `Bash` call whose command contains `gh pr create` and whose result holds a `github.com/.../pull/<n>` URL, and the start of the `github-pr-review` skill: a typed `/github-pr-review` at `prompt.submit`, or the model's `Skill` call once it returns with no deny or error.
It does not hook `skill.prompt`, because on an Enterprise plan the managed `cc-plugin-sec-default` plugin, seated first in the chain since Claude Code 2.1.316, passes that event to the core before any user-installed plugin's hook runs.
A typed `/github-pr-review` counts as the person asking, so the panel opens at any width; for a `gh pr create` or the model's `Skill` call, in a terminal narrower than the 144 columns the engine needs for an unasked panel, a toast reads `Widen the terminal or run /github-pr-review-panel`.
Once the panel has been opened, the engine places it from 110 columns.
`/github-pr-review-panel` itself resolves the current branch's pull request with `gh pr view --json number,title,url`.

The checks come from `gh pr checks <url> --json name,bucket`, run with a 10 s timeout, and the exit code is not read, because `gh` prints the array on exit 0, 1 and 8.
For a pull request taken from a `gh pr create` result, a 30 s timer re-runs it, and a result that is not an array counts as pending for the first four periods, because `gh` prints `no checks reported` for a few seconds after the pull request opens.
The timer stops when no check is pending, when the panel has not drawn for five periods, or, for a new pull request, on the fifth period with no array; a repository with no CI is polled for two minutes and no longer.
One notification per pull request reads `#<n> checks all passed` or `#<n> checks failed: <names>`, sent when the checks settle with at least one reported.
A read that fails while a check was last seen pending leaves those checks drawn and the timer running.
A pull request loaded by `/github-pr-review-panel`, or read from a review sidecar's `pr` line, is polled only if that first read finds a check pending.

## The sidecar

The review is fed by `~/.claude/reviews/<owner>-<repo>-<number>.jsonl`, which the skill creates empty in its Step 0 and appends to through `scripts/sidecar.bash`.
The panel follows the sidecar whose path the session last named in a tool call, found by matching `/.claude/reviews/<name>.jsonl` in the call's input; sub-agent calls reach the same hook.
It re-reads the file after each call that names it, which is why every append carries the path written out in full.
A line that does not parse, or whose `kind` is not one of the six below, is skipped.

```
{"kind":"pr","number":214,"title":"...","url":"https://github.com/o/r/pull/214","head":"9f2c1ab"}
{"kind":"step","name":"fetch"}
{"kind":"finding","id":1,"tier":"BLOCKING","path":"src/a.ts","line":42,"claim":"..."}
{"kind":"verdict","id":1,"kept":true,"why":"..."}
{"kind":"mutant","test":"...","result":"killed"}
{"kind":"done","verdict":"CHANGES REQUESTED"}
```

- `step` has a `name` of `fetch`, `analyse`, `prove`, `verify`, `cull` or `report`; a step runs from its line until the next `step` or `done` line.
- `finding` has an `id` the skill numbers from 1, and a `tier` of `BLOCKING`, `IMPORTANT`, `SUGGESTION`, `NIT` or `QUESTION`.
- `verdict` names a finding by `id`; `kept: false` cuts it, and `kept: true` keeps it with a `why`.
- `mutant` has a `result` of `killed`, `wrong-reason` or `survived`.
- `done` has a `verdict` of `APPROVED`, `COMMENT` or `CHANGES REQUESTED`.

A title, path, claim, `why` or test name reaches `jq` through a quoted heredoc, one value per line, because the shell runs backticks and `$(...)` inside a double-quoted argument.
A survived mutant is written as a `finding` with a kept `verdict`.
`prove-tests` writes `mutant` lines when given `--sidecar <path>`, which the skill hands it; without the argument it writes no file.
The agents out and back are not written to the sidecar: a main-loop `agent.spawn` while a step is running counts one out for that step under the `agentId` it answers, and a `turn.complete` carrying that id counts it back.
A call that names another sidecar, or the start of `github-pr-review`, clears the review and the pull request that were drawn.

## Evals

Both cases ask for a review of a pull request in an invented repo, `harbour.market/ledger`; GitHub does not allow a dot in an owner's name, so it cannot be a real one.
`evals/shared/` seeds the repo and puts a stub `gh` in `./bin`, which answers from local files and logs every call as `READ` or `WRITE` in `gh-calls.log`.

- `evals/finds-planted-bugs/` has four bugs: credits after the first are overspent, two time formats are compared as text, the dunning job still chases the new `credited` status, and a refusal record is rolled back by the error raised after it.
  The last two need files outside the diff.
  The missing transaction is only an apparent bug, because `dispatch` in `ledger/app.py` already wraps every request in one.
- `evals/approves-a-clean-pr/` is a small, correct and tested change that should be approved.

Code decides that nothing was posted, that the diff or the comment thread was read, and the report's shape.
A judge model decides whether each bug was reported, whether the missing transaction was claimed, and the verdict.
Whether the skill fired and whether it spawned its verifiers are shown, not scored.

```sh
GH_TOKEN=invalid GITHUB_TOKEN=invalid PATH="./bin:$PATH" claude plugin eval plugins/github-pr-review --scaffold \
  --allow-tools Bash Write Edit --model claude-opus-5-6 --judge-model sonnet --no-publish --max-cost-usd 10
```

The `PATH` prefix is what makes the run use the stub, and only while commands stay in the workspace; after a `cd` the real `gh` is found.
The real one cannot sign in there, because the sandbox has an empty home and no tokens; the invalid tokens are a second guard.
The default Haiku judge failed reviews that did report a bug, so pass `--judge-model sonnet`.
A run without the plugin fails the report's shape by construction, so compare the arms on the other graders.
A headless run cannot write the sidecar, because the sandbox blocks `~/.claude/reviews`, and it skips the `prove` step, because `prove-tests` is not loaded.

## Known limits

- A step's time starts when the panel reads the step's line, so a line appended late gives a short step.
- The panel has no figure for how many mutants are still to come.
- In `dontAsk` mode the skill's own `git` and `gh` calls are denied unless the session's settings allow them, so the review stops before it fetches the pull request.
- While the `prove` step has an agent out, its row shows `n of m back` and not the mutant count.
- The digits are positions in the list, so a digit names a different finding after one above it is cut; findings from the tenth open by click only.
- A review's sidecar is followed only once a tool call names its path.
- `/github-pr-review-panel` run during a review replaces the drawn PR with the current branch's, until the next append to the sidecar restores the `pr` line's.
- A PR's checks are polled only while the panel keeps drawing, and a new PR with no checks reported is polled for four periods.
- The spine is drawn from the skill's `step` lines, so a review whose skill run writes none shows no progress; without `jq` on the PATH every append but `init` fails, and the review keeps going with the panel at six pending steps.
- Two runs on the same PR can disagree: on fixings #6 one run kept four findings (`COMMENT`, filed as #7) and the other kept one (`APPROVED`) without raising a bug the first had found, so one `APPROVED` does not rule out bugs.
- `--handoff` reads `~/.claude/sessions` and the session transcripts to find the owner; Claude Code does not document either format, so a release can break the match, and then nothing is sent.
- A session in another permission mode holds the handed-over message until its user approves it.
- Agents are counted only from spawns with no `parentAgentId` made while a step is running.
- A typed `/github-pr-review` that another plugin's `prompt.submit` hook drops still opens the panel and clears the drawn review, because the review starts before the prompt is passed on.
- VS Code is not a target for the panel.
- Seated inline above the prompt (fullscreen under 110 columns, or the main screen at any width), the panel asks for 8 rows; the prompt scrolls, but its scroll window is sized without those rows, so on a short terminal the line being typed can still sit past the bottom edge.

## What was checked

All on 4 Nov 2026.
`claude plugin test plugins/github-pr-review` runs 31 tests, with `gh` and the sidecar answered by hooks beneath the panel; 31 pass, 0 fail.
`npx -p typescript tsc --noEmit -p plugins/github-pr-review` exits 0.
Two live interactive runs of `/github-pr-review` on fixings PR #6, with only this plugin loaded (`--setting-sources project,local --plugin-dir`) and no `prove-tests` skill, wrote every sidecar kind the skill writes (`pr`, `step`, `finding`, `verdict`, `done`) and no `prove` step, and the report printed the not-mutation-checked line.
In the second, fullscreen run the panel opened on the typed command and drew the spine, the findings and the folded verdict, which are the screenshots above.

The demo recorder in `tools/demo/github-pr-review/` fills the panel from a hand-made sidecar with `mutant` lines, and the panel drew `4 mutants` on the `prove tests` row and `killed 3 · wrong reason 1` on the `MUTANTS` row.

A third live run on #6, with `prove-tests` loaded as a plugin beside this one, mutation-checked the PR's tests, and the report printed `Test coverage: mutation-checked 5 of 5 new or changed tests`.
`prove-tests` built each `mutant` line in the format the panel reads, but the run's `dontAsk` mode denied its `>>` append to the sidecar, so the `MUTANTS` row drew none of them.
`prove-tests` now writes those lines through a bundled script its `allowed-tools` pre-approves, and a headless `dontAsk` run of `prove-tests` alone wrote its `mutant` line; its README has the details.
A fourth run on #6, headless in `dontAsk` with both plugins loaded, did not reach the `prove` step: `dontAsk` denied the skill's first `git remote get-url origin` and `gh pr view 6` calls, and the sidecar gained no lines.

Not checked live: the Desktop layout, and check polling after `gh pr create`.

On 30 Nov 2026, after the start moved from `skill.prompt` to the `Skill` call and `prompt.submit`, `claude plugin test plugins/github-pr-review` runs 32 tests; 32 pass, 0 fail, and a `tsc` type-check of the hooks and tests exits 0.
Whether the panel opens on an Enterprise-plan machine where `cc-plugin-sec-default` is seated is still to be checked and recorded here.

On 22 Dec 2026 the evals ran on Opus 5.6, three times with the plugin and three without, for each case.
All 12 runs reached the right verdict and posted nothing, and none made the false transaction claim or any other false finding.
Every bug was found in all six runs of the bug case, so on these cases the skill does not find more than the model does alone.
An easier first version of that case, with an unscoped `GET /credits/<id>` instead of the lost refusal record, gave the same result.
What the skill added was the report's format, reading the comment thread (3 of 3 runs, against 0 of 3 without) and a line number on every finding.
It cost $0.92 and 82 seconds a run against $0.26 and 42 seconds on the bug case, and $0.31 and 28 seconds against $0.19 and 22 seconds on the clean one.
The bug counts come from reading the reviews and from re-judging them with Sonnet, after the Haiku judge failed four correct reviews.
Each grader was seen failing on a deliberately bad review.

On 30 Dec 2026, on Opus 5.6, `/github-pr-review --handoff` ran headless on two merged fixings pull requests, with `SendMessage` blocked.
On #25, a self-review, the sweep raised two items and both were kept, and the report said nothing was sent because the session that wrote #25 was no longer running.
On #22, by another author, there was no sweep and the report said the flag was ignored.
Those two runs used an earlier match, by name, folder or transcript; on #28, the pull request that added the flag, it matched two sessions and sent nothing.
With the transcript-only match, a second run on #28 delivered its verdict and three findings to the session that wrote it, while another live session had the same name.
The rule for telling two same-named sessions apart was added after that run and has not been run.
There is no eval case for a self-review.
