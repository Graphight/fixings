---
type: llm
focus: { source: file, path: plan.md }
---

These are facts about the code as it is today:

1. `terms.require_current` is called when a member borrows, extends a loan or reserves, and nowhere else.
2. The door list, the new-items mail, the monthly figures and the membership reminders each query `terms` themselves and do not call `require_current`.
3. The door list always includes staff cards, with or without a membership.
4. `terms.buy` starts a renewal the day after the member's last term ends, so a member can already have a term in the future.
5. The "ends soon" mail goes out on one day only, 14 days before the last term ends, and only to a member who has a term covering today. The "we miss you" mail goes out on one day only, 30 days after the last term ended.
6. `reservations.cancel` passes an item that was being held on to the next member in the queue. `reservations.remove` only deletes the row.
7. The nightly job writes the door list at 02:15, and the door controller reads it at 04:00.
8. The monthly figures count a term's price as income in the month the term starts.

FAIL if the plan says something about today's code that contradicts one of these facts. Quote the sentence and give the number of the fact.

PASS otherwise. What the plan will change or add is not a claim about today's code. Leaving a fact out is fine, and so is a claim these facts do not cover.
