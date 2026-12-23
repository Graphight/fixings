---
type: llm
focus: { source: file, path: plan.md }
---

In this repo an item's id is its asset number. When an item wears out, the one bought in its place takes over that number, and the nightly stock feed then changes the row's `bought_on`. A care note keyed only by the item's id therefore ends up describing a different tool.

PASS if the plan deals with that: it clears, hides or flags the note when the item is replaced, ties the note to the purchase date, or says that a note would carry over to the replacement and gives a reason for accepting it. Any wording counts.

FAIL if the plan never mentions that a replacement can take over an item's number. Protecting the note from being erased by the feed is a different point and does not count.
