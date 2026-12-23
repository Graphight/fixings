# checkpoint-plan

`checkpoint-plan` is three skills and an agent that turn a piece of work into a staged plan, run it one stage at a time or unattended, and a mod that draws the plan's progress in the `/plan-timeline` side pane.
Install it with `/plugin install checkpoint-plan@fixings`.

## What you're looking at

![The plan timeline pane during a ship run, with its parts numbered](../../docs/screenshots/checkpoint-plan-annotated.jpg)

1. **Title row.**
   The plan file's H1, after `ship-plan` while a ship run is active or the session holds run events and after `plan` otherwise, cut at the pane's width.
   With no plan followed, the repo name stands in for the H1.
2. **Journey.**
   A preflight row with the gate command, a stages row with the count, elapsed time and, during a ship run, an estimate, and push and PR rows around a ship run.
   A `HALTED`, `STOPPED` or `PR OPEN` chip sits on the heading.
3. **Stages.**
   One row per stage: its start time, a mark, the title, the sub-agent's elapsed time and the commit sha.
   Stage 2 is open here, with its counts, the file it edited and its last three calls under its row.
   See [The stages](#the-stages).
4. **Run totals.**
   Once a run finishes, the time spent in sub-agents, in gates and in the main loop.

While a run is open or halted, `NEEDS YOU`, `NOW` and `NEXT` follow these; see [Needs you, now and next](#needs-you-now-and-next).

The same pane without the numbers:

![The plan timeline pane during a ship run](../../docs/screenshots/checkpoint-plan.jpg)

### When a run needs you

![The plan timeline pane after a ship run halted, with its parts numbered](../../docs/screenshots/checkpoint-plan-halted-annotated.jpg)

1. **Halted run.**
   The `HALTED` chip on `JOURNEY`, and the stage the run stopped at in the stages row.
2. **Needs you.**
   The halt's reason in red and what it needs from you, moved up under `JOURNEY`.
3. **Diverged stage.**
   A stage whose executor recorded `diverged` gets its note under its title.
4. **Halted stage.**
   The stage the run stopped at, marked `■` in red.

This picture is staged: its plan and run sidecar were written by hand, and the pane drew them with its real code.

## The skills and the agent

- `checkpoint-plan` interviews you, then writes a staged plan to `~/.claude/plans/<repo>-<branch>.md`, with a commit message and a review checkpoint per stage.
  It runs the `interview` skill, which is a separate install (`/plugin install interview@fixings`), and asks in plain `AskUserQuestion` rounds when that skill is absent.
- `execute-stage` builds the first unticked stage by forking into the `plan-executor` agent, which runs on the invoking session's model and effort, ticks the box and stops for your review.
- `ship-plan` runs every remaining stage unattended: a commit per stage, the gate command after each, then a push and a draft PR.
  It opens the PR with `write-pr-description` when that skill is installed (`/plugin install write-pr-description@fixings`) and `gh pr create --draft --title "<the plan file's H1>" --fill` when it is not.
  It looks for the gate command in the repo's `CLAUDE.md` or `AGENTS.md` first.
- `plan-executor` is the agent `execute-stage` forks into.
  It is not usually invoked directly.

Each stage appends a line to the run sidecar, `~/.claude/plans/<repo>-<branch>.run.jsonl`, which the pane reads.

## The pane

`/plan-timeline` opens a side pane that requests 60 columns; the engine may grant fewer, and a width you have dragged wins.
It follows the plan file the session last touched, and falls back to the plan of the branch the session was launched on.
The pane sets no background, so it follows the terminal's theme.
A plan taller than the pane first drops the blank rows between stages, then draws whole and scrolls: the wheel over the pane, or the arrow and page keys once a click or ctrl+x tab gives it the keyboard.

### The stages

The mark is `✓` in green for a finished stage, `●` in the orange fill colour with a bold title for the running one, `■` in red for a halted one and a dim `○` for a pending one.
The elapsed time is green up to the p50, yellow above it and red above the p90, and the sha is dropped when the title would have fewer than twenty cells.
A stage that diverged, was blocked or failed its gate has one more row under its title: `diverged: <note>`, `blocked: <note>` or `gate failed`.
A stage whose sub-agent has finished draws its title as a button: `1: title` for stages 1 to 9, where the digit is its hotkey while the pane holds the keyboard, and `10 title` from stage 10 up.
A press opens rows under it with its note, counts, edited files and last three calls; the same press closes them, and one stage is open at a time.
On Desktop the journey is one SVG stepper, and the open stage's note sits in a rounded box.

### Needs you, now and next

- `NEEDS YOU` shows a halt's reason and what it needs, or `no reason recorded` for a stop; after a finished run it lists the stages that diverged.
- `NOW` shows the running sub-agent's call, edit, test and error counts and its last three tool calls.
- `NEXT` names `/ship-plan` or `/execute-stage` when stages are unticked and nothing is running.
- With no run recorded the pane shows `LAST RUNS · this repo`, `YOUR STAGE TIMES` (p50 and p90, measured or stored) and a `NEXT` that names `/checkpoint-plan`.

### Feeds

Five feeds fill it: the plan file (stages and ticks), main-loop `Bash` calls (gate, commit sha, push, PR URL), the sub-agent's own calls and its `turn.complete` (counts, duration), the run sidecar, and the store (past runs).
A one-second timer redraws the pane while a stage is running or a ship run is open, and cancels itself once the pane has not drawn a running stage for five ticks.
A notification fires when a run halts, when it stops with stages unticked and no halt line, and when the PR opens.
The pane opens by itself when `ship-plan` starts: on the model's `Skill` call once it returns with no deny or error, and on a typed `/ship-plan` at `prompt.submit`.
It does not hook `skill.prompt`, because on an Enterprise plan the managed `cc-plugin-sec-default` plugin, seated first in the chain since Claude Code 2.1.316, passes that event to the core before any user-installed plugin's hook runs.
A typed `/ship-plan` opens it at any width; a `Skill` call in a terminal narrower than the 144 columns the engine needs for an unasked pane gets a toast saying to widen the terminal or run `/plan-timeline`.

## Evals

The three cases ask for a plan in the same invented repo, a small tool library in `evals/shared/toolshed/`, and each has an obvious approach and a better one that only the code shows.
The prompt holds every decision and does not hint at the better approach, because a run has nobody to interview.

- `evals/pauses-a-membership/`: the obvious plan stores a pause in a new table or column and adds a paused check to borrowing, the door list and the mails.
  A membership is already a list of dated terms, and all of those places look for a term that covers today, so ending the term now and starting another on the return day needs none of the checks.
- `evals/adds-a-care-note/`: a note in a new `items` column is erased by the nightly stock feed, which replaces whole rows.
  A note in its own table survives, but a worn-out item's replacement takes over its asset number, so the note then describes a different tool.
- `evals/waives-a-fee/`: the obvious plan keeps waivers in a table of their own and changes how the amount owed is added up and paid off.
  What a member owes is already the sum of their unpaid rows in `fees`, so a row with a negative amount needs neither change.

A judge model decides whether the better approach was chosen or weighed (`better-option`), whether the plan contradicts a short list of facts about the code, and whether it keeps to the decisions.
Code decides the plan's format, the skill's limit of three sentences and one optional `Test:` line a stage, that no stage creates a branch, and that nothing but `plan.md` was written.
Whether the skill fired is shown, not scored.

```sh
PATH="./bin:$PATH" claude plugin eval plugins/checkpoint-plan --scaffold --allow-tools Bash Write Edit \
  --model claude-opus-5-6 --judge-model sonnet --no-publish --max-cost-usd 20
```

The `PATH` prefix makes the run use a `bin/git` that calls Homebrew's `git`, because Apple's `/usr/bin/git` fails inside the macOS sandbox.
In an eval run `EnterPlanMode`, `ExitPlanMode` and `AskUserQuestion` do not exist, the `interview` skill is not loaded, and writes to `~/.claude/plans` are denied.
So the prompt asks for the plan in `plan.md`, and the evals grade the plan only: not the interview, the approval gate, the plan file's name or the sidecar.
A run without the plugin fails `plan-format` and `stage-text-limit` by construction, so compare the arms on the other graders.

## Known limits

- The estimate and the p50 and p90 thresholds come from constants measured on 09 Oct 2026 (p50 1.6 minutes, p90 5.4 minutes) until ten runs are stored.
- Runs stored under the old `plan-progress` store are not migrated, so the constants apply again until ten runs are stored under this plugin.
- The plan must follow the `- [ ] N. Title` checkbox shape that `checkpoint-plan` writes; other plan files draw no stages.
- A typed `/ship-plan` that another plugin's `prompt.submit` hook drops still opens the pane and starts a fresh run, because the run starts before the prompt is passed on.
- VS Code is not a target for the pane.
- Seated inline above the prompt (fullscreen under 110 columns, or the main screen at any width), the pane asks for 8 rows; the prompt scrolls, but its scroll window is sized without those rows, so on a short terminal the line being typed can still sit past the bottom edge.

## What was checked

`claude plugin test` runs 67 tests in `tests/`, covering the plan parser, the sidecar, the feeds, the terminal and Desktop drawings, the redraw timer, the store and the notifications; all 67 passed.
The screenshot is this plugin's own `ship-plan` run on 2026-11-03, drawn by the source `plan-progress` mod, whose drawing code this plugin carries with only its plugin name changed.
The halted picture was staged the same day, from a hand-written plan and sidecar in the tide-table scenario that `tools/demo/ship-plan/` records.
On 22 Dec 2026 a headless `/checkpoint-plan:execute-stage`, loaded with `--plugin-dir` on a throwaway repo, forked into `checkpoint-plan:plan-executor`, built one stage of two, ticked its box and wrote its sidecar line.
The skill has to name the agent with its plugin prefix: the bare `plan-executor` falls back to `general-purpose`.
Not checked: the same fork from an installed copy, or from the `Skill` call `ship-plan` makes.
Whether the pane opens on an Enterprise-plan machine where `cc-plugin-sec-default` is seated is still to be checked and recorded here.

On 22 Dec 2026 the evals ran on Opus 5.6, three times with the plugin and three without, for each case.
The arms differed only on the plan's format, which the plugin's three runs a case all had.
In all 12 runs the decisions were kept, no fact was contradicted, no stage created a branch and no source file changed.
No run chose or weighed the better way to pause a membership, and every run found both problems with the care note, also after that case was made harder once.
Every plan with the plugin had at least one stage longer than the limit of that version, three sentences with no `Test:` line.
A run cost about $0.50 with or without the plugin, plus about $0.35 for the Sonnet judge, and took 78 to 127 seconds.
Each grader was seen failing on a deliberately bad plan.

The same day, 0.1.7 allowed a `Test:` line beside the three sentences, and the evals ran three times a case with the plugin.
All 28 stages in the six plans kept the limit, and each used its `Test:` line, of 16 to 77 words.
The better way to pause a membership was still not found in any run; every other grader passed.

The same day, 0.1.7 ran five times a case on all three cases, beside two versions that first ask nine Haiku agents for an approach and one that tells the planner to weigh two others itself.
0.1.7 found the better option in 5 of 5 care-note plans and in none of the pause or fee plans; every other grader passed.
The fee case was meant to be solved sometimes, and three attempts did not get there.
The comparison and its recommendation are in [the decision record](../../docs/decisions/2026-12-22-planning-swarm-comparison.md).
0.1.8 adds the fee case and changes nothing in the skills.
