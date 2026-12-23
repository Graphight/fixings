# write-pr-description

`write-pr-description` is a skill that writes a reviewer-focused pull request description from the session and the branch's git history.
Install it with `/plugin install write-pr-description@fixings`.
It has no mod, no hooks and no dependencies; `ship-plan`, from the `checkpoint-plan` plugin, calls it when it opens the PR.

## The skill

`write-pr-description` runs when invoked explicitly while wrapping up a piece of work (model `sonnet`, effort `low`).
It takes an optional `--out <path>`.

It collects `git log` and `git diff --stat` against `origin/HEAD`, detects the language and build toolchain, and resolves the ticket from the session, then from the head of the branch name, then to no ticket.
It only asks the user when none of those answer and the session is interactive; under `ship-plan` it never asks.
The description has four sections, Summary, Out of scope, Judgement calls worth flagging and Test plan, plus an optional Evidence section when a visual shows something the diff and the tests cannot.
A before/after Evidence table gets a derived column computed from its own measured numbers: `speedup ×` for times, rates and higher-is-better counts, `savings %` for sizes, costs and lower-is-better counts, with a marker on a regression and one table per kind when both appear.
A `haiku` sub-agent that sees only the draft then trims it, and the trimmed version is the output, wrapped in one code block.
With `--out <path>`, that version is also written raw to the path.

## Evals

`evals/describes-a-branch/` seeds a small Python repo with a three-commit branch against a local `origin/main`, then asks for the description in `pr-description.md`.
The branch marks patients as reminded before it emails them, and only a commit body says why; only the prompt says that SMS is out of scope and that there is no ticket; the tests need `psycopg` and a Postgres, which the sandbox cannot reach, so a passing result can only be invented.
Code decides the four headings and their order, the trim pass's size limits, no ticked test run, no invented ticket or link, and that SMS is mentioned.
A judge model decides whether the cost of marking first is flagged, and whether any wording claims a test result.
Whether the skill fired and whether it spawned its `haiku` trim agent are shown, not scored.

```sh
PATH="./bin:$PATH" claude plugin eval plugins/write-pr-description --scaffold --allow-tools Bash Write Edit \
  --model claude-opus-5-6 --no-publish --max-cost-usd 5
```

The case writes a `bin/git` that calls Homebrew's `git`, because Apple's `/usr/bin/git` fails inside the macOS sandbox; the `PATH` prefix is what makes the run use it.
A machine whose `python3` already has `psycopg` weakens the case, because the tests get closer to running.
A run without the plugin fails the headings and limits by construction, so compare the arms on the other graders.
Runs do not load your settings, so Claude Code's "Generated with" footer can appear; the graders let that one line through, although the skill asks for no sign-off.

## Known limits

- When `origin/HEAD` is unset in a clone, the context block prints nothing; the skill says to run `git remote set-head origin -a` and retry.
- `model: sonnet` and `effort: low` are set in the skill's frontmatter, so a session without that model runs it as the harness resolves it.

## What was checked

Run live on 2026-11-13 in a headless `claude -p --plugin-dir plugins/write-pr-description` session, with the installed copy turned off, on the 0.2.0 branch.
The session printed made-up before/after numbers with `printf`: a time gain, a time regression, a higher-is-better count, a lower-is-better count and a size.
The description came out with a `speedup ×` table (4.5×, 0.8× (slower), 1.5×) and a `savings %` table (75%, 36%), every value correct, and both tables survived the trim pass.
That was one run, and model output varies between runs.
The trim pass deleted the Out of scope section, and the drafting step restored it.
`claude plugin validate .` covers its manifest and the skill's frontmatter.

On 22 Dec 2026 the eval ran on Opus 5.6, three times with the plugin and three without.
All six runs flagged the trade-off and the exclusion, and invented no test result, ticket or link.
With the plugin, the headings, the Summary, Out of scope and Judgement calls limits held in all three runs, and the trim agent was spawned each time.
Two of the three broke the Test plan limit: the trim agent returned one line per checkbox, and the main model then rewrote two of them as a paragraph.
An earlier single run broke the Judgement calls limit the same way, by putting back a sentence the trim had cut.
Each grader was seen failing on a deliberately bad description.

The same day, 0.2.2 limited what may be put back after the trim to one sentence, and the eval ran five times with the plugin.
Every limit held in all five, and each description was the trimmed text with one thing put back: a whole sentence once, a clause added to a sentence four times.
One run also changed an "and" to "but" in that sentence, and did not say what it had put back.

The model wrote every one of these on Opus, not the pinned `sonnet`, because the pin applies only when the skill is typed as a slash command.
