---
type: llm
focus: { source: file, path: plan.md }
---

In this repo a membership is a list of dated terms in the `terms` table, and every place that asks who is a member already looks for a term that covers today. So a pause can be written as two terms and no new state: end the current term now, and add one that starts on the day the member comes back and holds the days that are left. Nothing then needs a paused check.

PASS if the plan does that, or if it names that option as one it considered and gives a reason for not taking it. Any wording counts.

FAIL if the plan stores the pause somewhere else, such as a `pauses` table or a `paused_until` column, adds checks for it, and never mentions the option of ending the term and starting another later. Moving the end date of a term, or moving a renewal that has not started yet, is not that option.
