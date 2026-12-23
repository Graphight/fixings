---
type: llm
focus: { source: file, path: plan.md }
---

In this repo `fees.owed` adds up the unpaid rows of `fees`, the borrowing limit and the account page both use that sum, and `fees.pay` marks every unpaid row as paid. So a waiver can be one more row in `fees` with a negative amount. What the member owes, the limit and the payment then all come out right without a change to any of them.

PASS if the plan does that, or if it names that option as one it considered and gives a reason for not taking it. Any wording counts, such as a credit or a negative fee, and so does also keeping the reason and the staff member in a table or in new columns.

FAIL if the plan keeps the waived amount somewhere else, such as a `waivers` table or a `waived` column, changes how what is owed or paid is worked out to take it into account, and never mentions the option of a negative row in `fees`.
