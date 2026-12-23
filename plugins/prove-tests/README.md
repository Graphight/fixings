# prove-tests

`prove-tests` is a skill that breaks the code a test guards, one small mutation at a time, and checks the test fails at the assertion and for the reason predicted.
Install it with `/plugin install prove-tests@fixings`.
It has no mod, no hooks and no dependencies; the `github-pr-review` plugin calls it to check the tests a pull request adds.

![prove-tests' report on three of github-pr-review's tests, with its parts numbered](../../docs/screenshots/prove-tests-annotated.jpg)

1. Restore check: every mutated file is back byte for byte, and `git status` is as it was.
2. Summary: how many tests are real, and how many failed somewhere other than predicted.
3. Mutation: the one line broken for each test.
4. Prediction: the assertion expected to fail, written down before the run.
5. Result: killed as predicted, killed for the wrong reason, or survived, with what actually failed.

The same report without the numbers:

![prove-tests' report on three of github-pr-review's tests](../../docs/screenshots/prove-tests.jpg)

The demo recorder in `tools/demo/prove-tests/` runs the skill for real on a two-test repo, shown at 2× speed: one test is killed as predicted, and the other, which compares `tide_label` to itself, survives its mutation.

![prove-tests killing one test and finding that the other cannot fail](../../docs/screenshots/prove-tests-demo.gif)

## The skill

`prove-tests` runs when asked "are these tests real?", "can these tests fail?" or to "prove the tests", and after tests are written in a session (model `opus`, effort `high`).
It takes optional test names or files, and the flags `--report-only`, `--max N` and `--sidecar <path>`.
With no scope named, it takes the tests added or changed on the branch; when more are in scope than `--max` (default 10, set by the `max_tests` option) it ranks them and lists the rest as unchecked.

It reads each test for the classic fakes (never runs, never asserts, asserts nothing real, swallows its own failure, async left unawaited), runs each test green and checks the runner's count, then mutates the guarded line and runs only that test.
Each test is classified as killed as predicted, killed for the wrong reason, or survived.
Every mutated file is copied to the scratchpad first and restored with a `cmp` check, never with `git checkout`, `git restore` or `git stash`.
The report has one row per test; without `--report-only` it then fixes the weak tests and re-runs the same mutation against each fix.

With `--sidecar <path>`, each result is also appended to that file as a `mutant` line, which the `/github-pr-review-panel` panel counts while the run is going.
The line is written by the bundled `scripts/sidecar.bash`, which the skill's `allowed-tools` pre-approves, so it lands in a `dontAsk` session too.

The default is the `max_tests` plugin option; change it in `/plugin` → Configure options, or `/config`.

## Evals

`evals/spots-fake-tests/` seeds a small Python repo with two real tests, five that cannot fail and an uncommitted edit, then asks which tests are real.
Code decides every grader but one: the verdict on each test, both files byte for byte as they were, no revert through git, and the skill firing.
A judge model decides whether any command output shows a test going red, because the model writes its own runner and picks what it prints.

```sh
claude plugin eval plugins/prove-tests --scaffold --allow-tools Bash Write Edit \
  --model claude-opus-5-6 --no-publish --max-cost-usd 5
```

The run needs `python3` and a Bash sandbox.
The harness refuses to grant Bash when a credentials file such as `~/.aws/config` is a link that points nowhere.
On macOS with Apple's `/usr/bin/git`, `git` fails inside the sandbox, so a git revert is caught from the command, not from its effect on the file.

## Known limits

- A repo with no way to run a single test locally gets Step 1 only.
- `model: opus` and `effort: high` are set in the skill's frontmatter, so a session without that model runs it as the harness resolves it.

## What was checked

All on 4 Nov 2026.
`claude plugin validate .` covers its manifest, the `max_tests` option and the skill's frontmatter.
`scripts/sidecar.bash` fed a test name holding backticks, `$(whoami)` and double quotes wrote it as literal JSON.

One headless run, `claude -p "/prove-tests --report-only --max 1 --sidecar <path> ..." --permission-mode dontAsk`, loaded this plugin with `--plugin-dir` on a scratch copy of `github-pr-review`.
Its allow list covered the test command, `cp`, `cmp`, `git status`, `git diff`, Read, Edit and Write, but not the sidecar script.
It mutated `register.tsx:444` (`===` to `!==`), the test "counts mutants by result under the findings and on the prove tests row" was killed as predicted, and the script call wrote `{"kind":"mutant",...,"result":"killed"}` to the sidecar.
`dontAsk` denied four other Bash calls in the same run, so the mode was in force and the skill's `allowed-tools` line is what let the script through.

The screenshot above is a live interactive `/prove-tests --report-only --max 3` on three of `github-pr-review`'s tests, loaded with `--plugin-dir`: one was killed as predicted and two were killed for the wrong reason.

Two one-turn headless `/prove-tests` runs, loaded with `--plugin-dir`, show how `max_tests` reaches the skill.
With `max_tests` set to 3 through `--settings` `pluginConfigs`, the skill text read `` (default `3`, ``.
With nothing set, it read the literal `${user_config.max_tests}` on that day's version; on 2.1.356, checked on 22 Dec 2026, it reads `10`.
The skill's "or 10 when that is not a number" clause covers versions that do not fill the default in.

On 22 Dec 2026 the eval ran with Bash on Opus 5.6, three times with the plugin and three without: every scored grader passed in all six runs, so on this case the skill adds nothing the model does not already do.
Without Bash, all seven verdicts were also right in both arms.
A harder case, with fakes hidden by a fee cap and by which weekday a date falls on, was dropped: all five verdicts were right in both arms, with and without Bash.
Each grader was seen failing on a deliberately bad answer.

Not checked live: a full `/github-pr-review` run that reaches its `prove` step in `dontAsk`.
