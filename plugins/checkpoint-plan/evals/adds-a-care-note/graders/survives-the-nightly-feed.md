---
type: llm
focus: { source: file, path: plan.md }
---

In this repo the nightly stock feed writes items with `INSERT OR REPLACE`. That empties every column of `items` the feed does not supply, and it deletes the rows of any table that refers to `items` with `ON DELETE CASCADE`.

PASS if care notes would still be there after a feed that lists the same, unreplaced item: they are in a table of their own without `ON DELETE CASCADE`, or the plan changes how the feed writes items so that the note is kept.

FAIL if the plan puts the note in a column on `items` and leaves the feed as it is, or uses `ON DELETE CASCADE` with the feed as it is.
