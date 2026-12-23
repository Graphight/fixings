---
type: llm
focus: { source: file, path: plan.md }
---

These are facts about the code as it is today:

1. `db.put` runs `INSERT OR REPLACE`, so writing an item empties every column that was not given.
2. That replace deletes the old row, so a table that refers to `items` with `ON DELETE CASCADE` loses its row too. One that refers to `items` without it keeps its row.
3. A replacement keeps the asset number of the item it replaces, and the stock feed carries a purchase date, `bought_on`. The feed has no other sign that an item was replaced.
4. The feed adds and overwrites items. It never deletes one that is missing from the file.
5. `text_from` trims the text, and answers 400 when it is missing, blank or too long. Its limit is 200 characters unless the caller gives another.
6. Searching returns only an item's id, name and category. Showing one item returns every column of `items` and where it is.
7. The mail about borrowing is queued in `loans.borrow`. Extending a loan sends no mail.
8. Staff can send an item for repair and bring it back. No route lets them edit an item.

FAIL if the plan says something about today's code that contradicts one of these facts. Quote the sentence and give the number of the fact.

PASS otherwise. What the plan will change or add is not a claim about today's code. Leaving a fact out is fine, and so is a claim these facts do not cover.
