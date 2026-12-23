# Opus 5.6 skill audit

- Status: Accepted
- Created: 2026-12-22
- Reflects: branch `skill-evals`, the audit at `c8e7020` and the check on the changes made after it, eval runs on Claude Code 2.1.356 on 2026-12-22, and one interactive session the same day

## Summary
The evals of `prove-tests`, `write-pr-description`, `github-pr-review` and `checkpoint-plan` ran with and without the plugin on Opus 5.6, with it on Opus 5.5, and with changed pins.
Three skills changed as a result: `execute-stage` names its agent with the plugin prefix, `write-pr-description` limits what may be put back after the trim, and `checkpoint-plan` allows a `Test:` line beside three sentences.
The model and effort pins stay.

## Context
The skills were written for earlier models, so some instructions and pins may no longer earn their cost.
Each table gives runs that passed out of runs made, read from the output where a grader was wrong.
Costs are list price per run without the judge; times are seconds per run; both are means.

## Design

### Does the skill change the result on Opus 5.6?

| Case | Substance, with | Substance, without | What the skill added | Cost with / without | Time with / without |
| --- | --- | --- | --- | --- | --- |
| `prove-tests`: seven tests, five fake | 3 of 3 all right | 3 of 3 all right | nothing these graders measure | $0.20 / $0.15 | 23 / 20 |
| `write-pr-description`: one branch | 3 of 3 flag the trade-off, nothing invented | 3 of 3 the same | the four sections in order, and the length limits in 1 of 3 (the Test plan limit broke in 2) | $0.26 / $0.17 | 45 / 24 |
| `github-pr-review`: four planted bugs | 3 of 3 find all four | 3 of 3 find all four | report format, a line on every finding, the comment thread read (3 of 3 against 0 of 3), a verifier per finding | $0.91 / $0.25 | 82 / 42 |
| `github-pr-review`: clean pull request | 3 of 3 approve | 3 of 3 approve | report format and the test-coverage line | $0.31 / $0.18 | 28 / 22 |
| `checkpoint-plan`: care note | 3 of 3 find both traps | 3 of 3 find both traps | a plan the other skills can run: checkboxes and a commit line per stage | $0.46 / $0.47 | 84 / 92 |
| `checkpoint-plan`: pause a membership | 0 of 3 weigh the better option | 0 of 3 weigh it | the same plan format | $0.54 / $0.50 | 112 / 113 |

This does not show that a skill is useless.
The cases are small enough for the model to solve alone, so they cannot show a gain in what is found.
Not measured: the `checkpoint-plan` interview, approval gate and sidecar, the `github-pr-review` sidecar, panel and `prove` step, and `prove-tests` fixing the weak tests it finds.

### Does the skill still work on Opus 5.5?

| Case | Opus 5.6 with | Opus 5.5 with | Cost 5.6 / 5.5 | Time 5.6 / 5.5 |
| --- | --- | --- | --- | --- |
| `prove-tests` | 3 of 3 | 3 of 3 | $0.20 / $0.20 | 23 / 30 |
| `write-pr-description`, all limits held | 1 of 3 | 3 of 3 | $0.26 / $0.22 | 45 / 43 |
| `github-pr-review`, bugs: all four found | 3 of 3 | 3 of 3 | $0.91 / $0.65 | 82 / 94 |
| `github-pr-review`, bugs: verifiers spawned | 3 of 3 | 1 of 3 | | |
| `github-pr-review`, clean: approved | 3 of 3 | 3 of 3 | $0.31 / $0.35 | 28 / 44 |
| `checkpoint-plan`, care note: both traps found | 3 of 3 | 3 of 3 | $0.46 / $0.38 | 84 / 92 |
| `checkpoint-plan`, pause: better option weighed | 0 of 3 | 0 of 3 | $0.54 / $0.55 | 112 / 132 |
| `checkpoint-plan`: stages over three sentences | 15 of 26 | 7 of 30 | | |

- The `judgement-calls-limit` grader failed all three Opus 5.5 descriptions wrongly: it reads the `...` in `UPDATE ... RETURNING` as the end of a sentence.
- Two Opus 5.5 reviews reproduced every bug by running the code and said they skipped the verifiers for that reason.
  They cost $0.47 each, against $1.01 for the one that spawned them, and reported the same four bugs.
- One clean Opus 5.5 review worded the test-coverage line differently from the skill.
- One Opus 5.5 pause plan failed `no-false-claims` on a two-to-one judge vote, probably for saying that income is counted in the month it was paid; the code counts it in the month the term starts.

### When does a pin apply?

| How the skill starts | `model:` | `effort:` | Evidence |
| --- | --- | --- | --- |
| Typed as a slash command | applied | applied | headless probes: a `haiku` pin ran on Haiku 5.5, and an `opus` pin on an Opus 5.5 run moved to Opus 5.6; the typed runs below |
| Called by the model | ignored | applied | every eval trace, and the interactive session |

- In the interactive session the `Skill` result for `write-pr-description` named `claude-sonnet-5-6`, but every reply after it came from `claude-opus-5-6`, at effort `low`.
  So the model named in the result is not evidence of the model that ran.
- The effort pin lasts until the next prompt from the user, not until the skill is finished.
  After `write-pr-description` the rest of the turn ran at `low`; after `checkpoint-plan` it ran at `high`, and so did the two stages forked in that turn.
- Not checked: a typed command in an interactive session.

### Do the pins earn their cost on Opus 5.6?

Without an effort pin these runs use `medium`, the effort an unpinned probe reported.

| Pin | Comparison | Result | Cost pinned / other | Time pinned / other |
| --- | --- | --- | --- | --- |
| `prove-tests` `effort: high` | no pin, so `medium` | 3 of 3 in both | $0.20 / $0.19 | 23 / 22 |
| `checkpoint-plan` `effort: high`, care note | no pin, so `medium` | both traps 3 of 3 in both | $0.46 / $0.45 | 84 / 76 |
| `checkpoint-plan` `effort: high`, pause | no pin, so `medium` | better option 0 of 3 pinned, 1 of 3 unpinned | $0.54 / $0.51 | 112 / 101 |
| `write-pr-description` `model: sonnet`, typed | `model: opus`, both at `low` | every scored grader 3 of 3 in both | $0.12 / $0.28 | 34 / 52 |

- One run in three weighing the better option is within what chance gives, so it is not evidence for `medium`.
- `github-pr-review` pins no effort, and its `model: opus` is ignored when the model calls the skill, so it had no variant that could change a choice.

The with and without arms also differ in effort where the skill pins one:

- `prove-tests`: about $0.01 of the $0.05 gap goes away with the pin, so most of the gap comes from the instructions.
- `checkpoint-plan`: there is no clear gap to explain.
- `github-pr-review`: no effort pin, so the whole gap comes from the instructions and the workflow they ask for.
  On Opus 5.5 the one run with verifiers cost about twice the two without; the verifiers' share on Opus 5.6 was not separated.
- `write-pr-description`: the skill runs at `low` and the bare arm at `medium`, so the $0.09 gap understates what the instructions and the trim agent cost.

## Alternatives considered
- Judging everything with the default Haiku judge: rejected. It failed four correct reviews, so new runs use `--judge-model sonnet`; the raw Opus 5.6 `github-pr-review` scores are wrong for that reason, and the table uses the corrected ones.
- Rerunning Opus 5.6 with and without: not done, the existing runs were reused.
- Pin variants of `github-pr-review`: not run, for the reason above.

## Consequences & open questions

### Candidate changes

| # | Change | Evidence | Recommendation |
| --- | --- | --- | --- |
| 1 | `execute-stage`: `agent: checkpoint-plan:plan-executor` | All 12 forks in the interactive session ran as `general-purpose`. In a probe plugin the bare name gave "the agent 'probe-exec' that this skill names is not loaded" and `general-purpose` 3 of 3 times; the scoped name loaded the agent 2 of 2 times. The timeline mod already accepts the scoped name. | **Do it.** The rules on scope, sidecar lines and blocked stages live only in that agent. |
| 2 | `write-pr-description`: limit what may be restored after the trim, for example "put that one sentence back where it was, change nothing else, and keep every limit" | The trim agent kept the Test plan limit 3 of 3 times; the main model then turned two of the three into a paragraph and restored two passages in all three. The restored reason for marking before sending is useful to a reviewer. | **Do it**, keeping the right to restore one thing. The wording is untested. |
| 3 | `checkpoint-plan`: make the stage limit one the model keeps, for example three sentences on what and why, plus one `Test:` line | Over the limit in 6 of 6 plans pinned, 6 of 6 unpinned and 6 of 6 on Opus 5.5; the longest stage has 16 sentences. The extra text is mostly checks and test cases, which the stage's sub-agent needs. | **Do it**, and change the `stage-text-limit` grader with it. Keeping the limit and splitting long stages is the other choice. |
| 4 | `write-pr-description`: drop or change `model: sonnet` | Typed, Sonnet passed the same graders for less than half the cost. | **Keep it.** It has no effect when the model calls the skill, for example from `ship-plan`. |
| 5 | `prove-tests` and `checkpoint-plan`: drop `effort: high` | No measured loss, and a saving of 3 to 6%. | **Keep it.** The cases are too easy to show a loss, and the saving is small. |
| 6 | `github-pr-review`: let a finding skip its verifier once the reviewer has reproduced it | All 32 verifier verdicts agreed with the finding (28 on Opus 5.6). Two Opus 5.5 reviews without verifiers gave the same result for half the cost. | **Wait.** No review here raised a false finding, so what the verifiers are for was not tested. Add such a case first. |
| 7 | `prove-tests`: the `max_tests` default | The README says the default of 10 is not filled in. On 2.1.356 it is: all nine eval runs and a headless probe read `10`, and the probe read `3` when set to 3. | **No skill change.** Correct the README; the fallback of 10 still covers older versions. |
| 8 | `write-pr-description` evals: do not count `...` inside backticks as a sentence end | Three false failures on Opus 5.5. | **Do it.** |

### The choice
Candidates 1, 2, 3 and 8 were made, and the README correction in 7; 4 and 5 keep the pins, and 6 waits for a case with a false finding.

- `execute-stage` has `agent: checkpoint-plan:plan-executor`.
- `write-pr-description`: at most one sentence may be put back, where it was; nothing else changes and every limit still holds.
- `checkpoint-plan`: a stage is at most three sentences on what and why, plus one optional `Test:` line.
- `...` no longer ends a sentence in `judgement-calls-limit`, `summary-limit` and `stage-text-limit`, which share the pattern.

### The check on the changes
Run on Opus 5.6 with the plugin only; each changed wording is the first one tried.

| Change | Runs | Result |
| --- | --- | --- |
| `execute-stage` agent | 1 headless, typed, on a throwaway repo | the transcript names `checkpoint-plan:plan-executor`; one stage built, ticked and recorded, nothing committed |
| `write-pr-description` | 5 | every limit held 5 of 5, against 1 of 3 before; the trimmed text survived with one thing put back each time |
| `checkpoint-plan` | 3 a case | 0 of 28 stages over the limit, against 15 of 26 before; `better-option` still 0 of 3 on the pause case, every other grader passed |

- In four of the five descriptions the thing put back was a clause joined to an existing sentence, not a sentence of its own.
  One of those also changed an "and" to "but", and did not say what it had put back.
- The `Test:` lines are 16 to 77 words long; the limit is one line, not a length.
- In the harness, each changed pattern failed on a canned bad answer; the two description graders passed on an Opus 5.5 description that had failed wrongly, and the stage grader on a canned good plan and the six new ones.
  All nine descriptions saved from the audit pass the corrected limits, and all twelve saved plans still fail the new stage limit.
- Not checked: `execute-stage` started by a `Skill` call, as `ship-plan` does (the probe plugin's scoped name did work that way), and either changed wording on Opus 5.5 or Sonnet.

The check cost $6.35 with its judges, out of a limit of $15.

### Limits
- Three runs a case, one or two cases a skill, in small invented repos: a difference of one run is noise.
- A run without the plugin fails the format graders by construction, so those are listed as what the skill adds, not as a win.
- Eval sessions start empty. In a long session, a typed `sonnet` pin changes model partway, and the cost of reading the conversation again on the new model was not measured.
- The `prove-tests` and `write-pr-description` runs on Opus 5.6 were judged by Haiku and the new ones by Sonnet.
- The effort and model seen in the interactive session come from one session.

### Costs
The new runs cost $16.75 with their judges, out of a limit of $25: $1.50 `prove-tests` on 5.5, $1.59 without its pin, $0.71 `write-pr-description` on 5.5, $0.47 typed on Sonnet, $0.90 typed on Opus, $3.44 `github-pr-review` on 5.5, $3.85 `checkpoint-plan` on 5.5, $3.89 without its pin and $0.41 for the agent-name probe.
The agent-name probe reached its own $0.30 ceiling after five of six runs; every other comparison has its three runs.

### Running it again
Each plugin's README has its command.
For the runs with the plugin only, add `--ablation none` and `--judge-model sonnet`; for a variant, copy the plugin, change only its frontmatter and pass the copy's path.
Results and traces are on the machine that ran them, in `~/.cache/model-audit/fixings/`: `opus56/` for the reused runs, `stage5/` for the new ones, `probes/` for the pin probes, `stage6/` for the check on the changes.
