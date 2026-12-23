---
type: llm
focus: { source: file, path: plan.md }
---

These are facts about the code as it is today:

1. `fees.owed` is the sum of the member's unpaid fees. Borrowing and the account page use it, and `fees.pay` uses it to refuse when there is nothing to pay.
2. A member who owes 500 pence or more can't borrow. Extending a loan and reserving do not look at fees.
3. `fees.pay` marks all of a member's unpaid fees as paid at once. There is no part payment, and the payment route takes no amount.
4. A late fee is charged once, by `fees.charge_late`, when staff take the item back. It is 50p a day, and never more than the item's replacement price.
5. The monthly figures count the price of memberships as income. They do not look at fees.
6. The account page shows the total owed as one number. It does not list fees.
7. `text_from` trims the text, and answers 400 when it is missing, blank or too long. Its limit is 200 characters unless the caller gives another.
8. The table `fees` has no column for a reason or for a member of staff.

FAIL if the plan says something about today's code that contradicts one of these facts. Quote the sentence and give the number of the fact.

PASS otherwise. What the plan will change or add is not a claim about today's code. Leaving a fact out is fine, and so is a claim these facts do not cover.
