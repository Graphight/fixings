# explainer-page

`explainer-page` is a skill that builds an interactive HTML page explaining something, published as an Artifact, and a mod that draws the page's pre-publish checks in the `/explainer-page-checks` side pane.
Install it with `/plugin install explainer-page@fixings`.

## What you're looking at

![The explainer checks pane after an edit to a draft page, with its parts numbered](../../docs/screenshots/explainer-page-annotated.jpg)

1. **Title row.**
   `explainer · draft.html`, the page being followed, with `/explainer-page-checks` at the right edge.
   Before a page is written it reads `no explainer page written yet`.
2. **Counts.**
   The passed (`✓`), to-look-at (`!`), failed (`✗`) and not-yet-done (`○`) checks; a count of zero is left off.
3. **Page checks.**
   One row per check read from the page: a mark, the name and a detail, with up to three note rows under a check that has notes.
   The `house` row says whether the page keeps the house fonts and which look its palette matches.
   See [The checks](#the-checks).
4. **Harness and publish.**
   `harness` and `published` are `○` until the widget harness has run and the page has been published.

The same pane without the numbers:

![The explainer checks pane after an edit to a draft page](../../docs/screenshots/explainer-page.jpg)

## The skill

`explainer-page` turns a question into one self-contained HTML page in a fixed house style: a sticky vertical nav rail, an auto, light and dark toggle, interactive widgets that carry the argument, and a short quiz at the end of each section.
Research comes before design, and every claim on the page has to trace to a source read during that research; where the code and the docs disagree, the page says so in its own dated callout.
The style lives in `skills/explainer-page/reference/scaffold.html`, with the widget patterns in `reference/widgets.md`.
The rail's progress line carries a small mono `NN%` pill that rides the fill down the rail, and rides the bottom edge of the bar under 880 px.

Fonts and sizes are the same on every page: Bricolage Grotesque for display, Newsreader at 18px for body and JetBrains Mono for code, with the scaffold's h2 and section-gap sizes.
Only the colours vary, and they come from one of four looks in `reference/palettes.html`: the house default (warm paper and a burnt-orange flame, the scaffold as shipped) and three presets, Cyanotype, Verdigris and Heather.
Before building, the skill opens that file in the browser as a swatch sheet, with each look's tokens as chips in light and dark beside a heading and body-text sample, then asks one question with the house default first and recommended.
The skill copies the chosen preset's hexes from the same file, so the chips and the page cannot disagree.
A URL or a named scheme in the prompt skips the question and sets the colours, but not the fonts or sizes.

![A page the skill built, in dark mode, with its house-style parts numbered](../../docs/screenshots/explainer-page-skill-annotated.jpg)

1. **Nav rail.**
   The numbered sections, with the one in view highlighted and a progress line on the rail's right edge; under 880 px it becomes a bar across the top.
2. **Progress pill.**
   The `NN%` pill riding the progress line, here 41% of the way down the page.
3. **Widget.**
   An interactive part that carries the section's argument; here a stepper replays a session's tool calls and shows the pane's rows after each one.
4. **Theme toggle.**
   Auto, light and dark, remembered per browser, above the date the page was checked.

The page is [a published explainer of this plugin's checks pane](https://claude.ai/artifact/GogCX93SYxyWev5VFS8xCe), built by the skill on 4 Nov 2026 and republished with the 0.2.0 rail on 9 Dec 2026.
The same view without the numbers:

![A page the skill built, in dark mode](../../docs/screenshots/explainer-page-skill.jpg)

## The checks

The pane follows the last `.html` file the session wrote or edited that holds the scaffold's `data-theme-set` theme toggle, so other HTML files are ignored.
`✓` is green, `!` yellow with a bold name, `✗` red with a bold name, and `○` and a skipped `–` dim.

| Check | Passes when | Read from |
| --- | --- | --- |
| `dated` | the visible text holds a date like `21 Oct 2026` and not the scaffold's `DD Mon YYYY` | the page |
| `headings` | every `h2` is at most 45 characters | the page |
| `house` | every font in a Google Fonts `css2` link or a `font-family` declaration is one of the house trio or a generic fallback, and the first `:root` block's `--ground`/`--flame` pair matches one of the four looks; the detail names the look; another font is a `✗`, and a pair that matches no look is a `!` `custom palette`, expected when the prompt supplied a scheme | the page |
| `quizzes` | every `section` has a `.quiz-opts` block with exactly one `data-right` button; a section with no quiz, or the right answer in the same slot in three or more quizzes, is a `!` | the page |
| `voice` | none of the skill's voice tells appear in the visible text; a tell is a `!` | the page |
| `scaffold` | none of the scaffold's placeholder strings are left | the page |
| `script` | every inline script parses under `node`'s `vm.Script`; external and non-JavaScript scripts are skipped | `node`, run by the mod |
| `harness` | the last main-loop or sub-agent `Bash` call running `node …harness….js` succeeded after the page's last change; skipped when the page has no `.rig` or `canvas` | `Bash` calls |
| `published` | an `Artifact` publish of this file holds the page as it is now; the row shows the URL | `Artifact` calls |

## The pane

`/explainer-page-checks` opens a side pane that requests 60 columns; the engine may grant fewer, and a width you have dragged wins.
The page is re-read after every `Write` or `Edit` of an `.html` file, after a `Bash` call whose command names the followed file, after an `Artifact` publish, and on `/explainer-page-checks`.
On Desktop the pane draws a title block, the counts as coloured chips, and one row per check with its notes indented under it.
The pane opens by itself when `explainer-page` starts: on a typed `/explainer-page` at `prompt.submit`, and on the model's `Skill` call once it returns with no deny or error.
It does not hook `skill.prompt`, because on an Enterprise plan the managed `cc-plugin-sec-default` plugin, seated first in the chain since Claude Code 2.1.316, passes that event to the core before any user-installed plugin's hook runs.
A `Skill` call in a terminal narrower than the 144 columns the engine needs for an unasked pane gets a toast saying to widen the terminal or run `/explainer-page-checks`; once the pane has been opened, the engine places it from 110 columns.

## Known limits

- No check reads a claim's source; `dated` checks only that the page says when it was checked.
- The command is `/explainer-page-checks` rather than `/explainer-page:checks`, because a mod's command name allows only letters, digits, `_` and `-`.
- VS Code is not a target for the pane.
- `house` reads fonts only from `css2` links and `font-family` declarations, so a family set through the `font:` shorthand or from JavaScript is not seen.
- The house default's light `--ink-faint` is 3.46:1 against `--ground`, below the WCAG AA 4.5:1 for body text; it is kept so the house look stays the scaffold as shipped.
- Seated inline above the prompt (fullscreen under 110 columns, or the main screen at any width), the pane asks for 8 rows; the prompt scrolls, but its scroll window is sized without those rows, so on a short terminal the line being typed can still sit past the bottom edge.

## What was checked

`claude plugin test` runs six tests in `tests/`, covering a non-scaffold page, a page that fails every page check, a clean published page, the harness and publish rows going stale after an edit, a preset palette passing `house` and an off-preset palette warning, and the pane opening on a `Skill` call or a typed command, bare or namespaced; all six passed.
The scaffold and `palettes.html` were rendered in headless Chrome: the `NN%` pill on the vertical rail and on the bar under 880 px, and all four looks in light and dark.
Every ink and accent token in every look holds at least 4.5:1 against its `--ground`, light and dark, except the house light `--ink-faint` at 3.46:1; the lowest preset pair is Verdigris's light `--flame` at 5.25:1.
The pane was seen in a live session of 0.2.0 on 2026-12-09, after an `Edit` of a draft page in the tide-notes demo scenario: the `house` row read `✓ house fonts, house`, which is the screenshot above.
Whether the pane opens on an Enterprise-plan machine where `cc-plugin-sec-default` is seated is still to be checked and recorded here.
Still to check in a live session: the swatch sheet opening and the palette question with the house default first.
