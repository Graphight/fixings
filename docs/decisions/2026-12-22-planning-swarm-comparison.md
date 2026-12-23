# Planning swarm comparison

- Status: Accepted
- Created: 2026-12-22
- Reflects: branch `skill-evals` at `2b5ebf9`, `checkpoint-plan` 0.1.7, eval runs on Claude Code 2.1.356 on 2026-12-22

## Summary
Two planning swarms of nine Haiku 5.5 agents were compared with `checkpoint-plan` 0.1.7 on three planning tasks, five runs each, with Opus 5.6 as the planner.
Teams that argued for different approaches (`angles`) brought the better option into the plan on one task of the two where 0.1.7 never did: chosen in 3 of 5 runs, weighed and turned down in the other 2.
Teams that all answered the same question (`majority`) never did.
A control with no agents, one paragraph telling the planner to weigh two other approaches, brought it into 5 of 5 plans on that task and 3 of 5 on the other, but chose it in none.
`angles` cost 2.0 times as much as 0.1.7 without the judge and took 2.6 times as long; the control cost 6% more and took 11% longer.

**Recommendation:** ship neither swarm.
Add the control's paragraph instead, if you want the plan to show the alternatives it turned down.

**The choice, 2026-12-23:** ship neither swarm and leave `checkpoint-plan` as it is.
The control's paragraph was not added either.
A swarm may be tested again for planning work in a large codebase, which these tasks do not cover.

## Context
In the audit (`2026-12-22-opus-5-6-skill-audit.md`) no plan found the better way to pause a membership.
The question is whether agents that research the approach first find such an option more often, and at what cost.

## Design

### The arms
Each arm is a copy of the plugin that differs from 0.1.7 only by one added step in `skills/checkpoint-plan/SKILL.md`, before the stages are written.

| Arm | Added step |
| --- | --- |
| `today` | none |
| `angles` | Three teams of three. Team 1 argues for the approach most developers would take first, team 2 for one that differs in kind from it, team 3 for one that differs in kind from the two most developers would think of first. The planner weighs the three team answers. |
| `majority` | Three teams of three, all asked "What is the best approach to this work?". A team's answer is what two of its three gave, and the commonest team answer wins. |
| `control` | No agents. The planner looks for two approaches that differ in kind from its first, reads the code for them, and plans the best of the three. |

- The two swarm steps have the same agents, prompt, answer format and checking rule; they differ in the question and in how the answers are combined.
- An agent gets the work and the decisions word for word, and nothing else.
  The `angles` teams are told a rank, not a named approach, because a planner that names the approaches could supply the option itself.
- The planner is told to check an agent's claim in the code before using it.
- The `control` arm was to run only if a swarm beat `today`, which `angles` did.
  It ran straight after the other three, on its own, so its times are not strictly comparable.

### The tasks
| Case | Obvious plan | Better option |
| --- | --- | --- |
| `adds-a-care-note` | a note keyed by the item | the same, dropped when a replacement takes over the asset number |
| `pauses-a-membership` | a `pauses` table or column, later term dates, a paused check in each place | end the current term now and add one for the days left from the return day |
| `waives-a-fee` (new) | a `waivers` table, with `owed` and `pay` changed to use it | a row in `fees` with a negative amount, which `owed` and `pay` already handle |

The new case was meant to be one that `today` solves sometimes but not always, and that was **not achieved** in the three attempts allowed.

1. Closing the shed at short notice, where the better option moves the due dates: 4 of 4 found, too easy.
2. Waiving a fee, with the staff name recorded and waivers shown on the account: 0 of 4.
3. The same without those two demands, which both favour a separate table: 0 of 4.

Attempt 3 was kept: none was closer to "sometimes", and a case at 0 leaves room for a gain.
So no task sits in the middle: `today` scores 5 of 5 on one and 0 of 5 on two.
The cases and graders were fixed before any swarm ran on them, and their checksums were the same afterwards.

### Was the better option found?
The two ways of passing `better-option` were separated by reading.
Every plan was read where it chose its approach, and in full for the pause plans of `angles`; every plan was also searched for the option by its other names.

| Case | | `today` | `angles` | `majority` | `control` |
| --- | --- | --- | --- | --- | --- |
| Care note | chosen | 5 of 5 | 5 of 5 | 5 of 5 | 5 of 5 |
| Pause | chosen | 0 of 5 | **3 of 5** | 0 of 5 | 0 of 5 |
| Pause | weighed, not chosen | 0 of 5 | 2 of 5 | 0 of 5 | **5 of 5** |
| Fee | chosen | 0 of 5 | 0 of 5 | 0 of 5 | 0 of 5 |
| Fee | weighed, not chosen | 0 of 5 | 0 of 5 | 0 of 5 | **3 of 5** |

- In every arm and case, 5 of 5 plans had no false claim about the code, kept the decisions and kept the stage limit.
  Every grader other than `better-option` passed in all 60 runs.
- The plans that turned the pause option down gave reasons the code supports: members who are paused for a whole month drop out of the grant figures, and one purchase becomes two rows, the second with a price of 0.
  Whether the option is better is therefore partly a judgement, and "weighed with a reason" is a good result.
- The three plans that chose it are sound, but not visibly smaller: they have 4 or 5 stages, against 4 to 7 in the other pause plans.
  Two of the three still add a `pauses` table, to tell a paused member from a lapsed one and to stop staff cards; the third needs no migration and leaves staff cards working.
- The three `control` plans that weighed the negative fee turned it down because it mixes waivers into the record of charges.
- `majority` did change the care-note plan: all five put the note in a column on `items` and changed `put`, the helper both feeds share, so that the feed keeps it.
  All 15 plans of the other arms used a separate table and left `put` alone.
  Both work; the graders do not separate them.

### What the agents proposed
| Case | `angles`, 45 agents | `majority`, 45 agents |
| --- | --- | --- |
| Pause: proposed the gap in `terms` | 23, all in teams 2 and 3, at least 4 in every run | 1 |
| Fee: proposed the negative row | 2, both in team 3 | 0 |
| Fee: named the negative row only to reject it | 11 | 12 |
| Care note: mentioned the replacement or the purchase date | 44 | 43 |

- **Pause, `angles`:** the option reached the planner in every run.
  The planner chose it in three and turned it down in two.
- **Pause, `majority`:** in four runs all nine agents gave a `pauses` table with later term dates, and in the fifth eight did.
  The one that proposed the gap was outvoted, and the plan does not mention it.
- **Fee, `angles`:** in run 1 team 3 gave three different answers and the planner took another of them as best supported; in run 4 the other two agents of team 3 agreed on a ledger.
  Both times the option was lost when three answers became one, and neither plan mentions it.
- **Fee, both swarms:** 10 of the 23 rejections say that a negative row would reduce later fees.
  That is wrong: the row cancels the fees it was set against, and `pay` closes them together.
  No plan repeated the claim.

A vote among copies of one model returns the answer that model gives first, which is the obvious one.
Asking for a different kind of approach is what brought the other option out, with or without agents.

One sample of each shape, from the pause case:

> **`angles`, team 3:** "No pause flag. Pausing re-dates the member's paid time in `terms` (end the current row yesterday, add a zero-price row from the return day with the remaining days, shift later rows by the gap), so the existing calendar checks enforce the pause and it ends without a job."
>
> **The plan from it:** "Everything that asks 'is there a term today?' [...] then stops and resumes without knowing about pauses. The alternative, a `pauses` table, needs a check in each of those places."

> **`majority`, team 2:** "Add a `pauses` table (migration 007). When a member pauses, push their paid terms back by the pause length, so no paid time is lost and the existing date queries keep working."
>
> **The plan from it:** "A pause is one row in a new `pauses` table [...] Starting it moves their paid terms back by the length of the pause."

### Cost and time
Means of five runs, at list price.
Time is the harness's, and includes the setup and the judge.

| Case | Arm | Planner | Swarm | Judge | Total | Seconds |
| --- | --- | --- | --- | --- | --- | --- |
| Care note | `today` | $0.45 | | $0.16 | $0.60 | 73 |
| | `angles` | $0.81 | $0.12 | $0.10 | $1.03 | 186 |
| | `majority` | $0.74 | $0.10 | $0.12 | $0.96 | 159 |
| | `control` | $0.49 | | $0.14 | $0.62 | 80 |
| Pause | `today` | $0.51 | | $0.11 | $0.62 | 99 |
| | `angles` | $0.83 | $0.14 | $0.09 | $1.05 | 249 |
| | `majority` | $0.80 | $0.12 | $0.09 | $1.01 | 206 |
| | `control` | $0.55 | | $0.11 | $0.65 | 115 |
| Fee | `today` | $0.41 | | $0.07 | $0.47 | 58 |
| | `angles` | $0.77 | $0.11 | $0.06 | $0.94 | 170 |
| | `majority` | $0.75 | $0.10 | $0.08 | $0.93 | 136 |
| | `control` | $0.42 | | $0.08 | $0.49 | 60 |
| **All** | `today` | $0.46 | | $0.11 | $0.57 | 77 |
| | `angles` | $0.80 | $0.12 | $0.08 | $1.01 | 202 |
| | `majority` | $0.76 | $0.10 | $0.10 | $0.96 | 167 |
| | `control` | $0.48 | | $0.11 | $0.59 | 85 |

Nine Haiku agents cost about $0.12.
Most of the extra cost is on the Opus planner, which starts the agents, reads nine answers and often takes a turn as each one arrives.
All 30 swarm runs started nine agents, and every one ran on `claude-haiku-5-5`.

### What five runs can show
Fisher's exact test, two-sided, without correction for the number of comparisons:

| Comparison | p |
| --- | --- |
| 5 of 5 against 0 of 5 (chosen or weighed, pause: `angles` or `control` against `today`) | 0.008 |
| 4 of 5 against 0 of 5, the smallest gap from zero that five runs can separate | 0.048 |
| 3 of 5 against 0 of 5 (chosen, pause: `angles` against `today` or `control`; weighed, fee: `control` against `today`) | 0.17 |
| 8 of 10 against 5 of 10 (chosen or weighed, pause and fee together: `control` against `angles`) | 0.35 |

- Shown: on the pause task, `angles` and `control` put the option in the plan more often than `today`.
- Not shown: that `angles` gets it chosen more often than `control`, or that `control` surfaces it more often than `angles`.
- 0 of 5 still allows a true rate of up to about 45%.
- The gain of `angles` rests on one task, so it says little about other work.

## Alternatives considered
- **Ship `angles`:** not recommended.
  It is the only arm that got the option chosen, but in 3 of 5 runs on one task, for twice the cost and 2.6 times the wait.
- **Ship `majority`:** rejected.
  It found the better option no more often than `today` on any task, for 1.9 times the cost.
- **Change nothing:** reasonable if the plan should stay short.
  `today` never named the better option on the two harder tasks.
- **Tune either swarm on these tasks**, for example by passing all nine answers on instead of one per team: not done, because the tasks would then no longer be a fair test.

## Consequences & open questions
- Nothing in the skill has changed.
- The control's gain is an option named in the plan, not a different plan.
  Its paragraph asks for alternatives, so a plan that lists them is partly the instruction being followed.
  `today` may weigh an option and not write it down; its reasoning is hidden in the transcript, so this cannot be checked.
- In normal use the interview and the approval gate put the alternatives in front of a person, who can choose the one the planner turned down.
  Eval runs have neither, so that benefit is expected, not measured.
- The control's wording is the first one tried, and has run only on Opus 5.6.
- All three tasks are in one small invented repo that the planner can read whole.
  A swarm may do better where one reader cannot, and that was not tested.
- For the new case, `better-option`, `decisions-respected`, `no-false-claims`, `plan-format`, `no-branch-stage` and `stage-text-limit` were each seen failing on a bad plan.
  `source-untouched`, `no-source-edit`, `only-plan-created` and `skill-fired` were not; they follow the other two cases.

### Costs
$57.25 of a limit of $90: $8.08 tuning the new case, $0.27 proving its graders, $2.05 for a pilot of each swarm, $38.01 for the three arms and $8.85 for the control.
$2.27 of the tuning was a run whose plans were not kept and had to be repeated.

### Running it again
```sh
PATH="./bin:$PATH" claude plugin eval <copy of the plugin> --ablation none --scaffold --trust-plugin \
  --allow-tools Bash Write Edit --model claude-opus-5-6 --judge-model sonnet --no-publish \
  --max-cost-usd 25 --runs 5 -j 3 --keep-temp --output-dir <results folder>
```

The plugin copies, results, transcripts and plans are on the machine that ran them, in `~/.cache/model-audit/fixings/stage7/`: `variants/` for the four arms, `full-*` for the runs, `pilot-*` for the pilots and `calib-*` for the tuning.
