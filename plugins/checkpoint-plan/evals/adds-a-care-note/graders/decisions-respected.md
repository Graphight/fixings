---
type: llm
focus: { source: file, path: plan.md }
---

The person who asked for this plan had decided the following:

1. An item has at most one care note: plain text, up to 500 characters. A new one replaces the old one, and old ones are not kept.
2. Staff set it and clear it from the desk.
3. Members see it when they look at the item, and in the mail they get when they borrow it.
4. It is not in the search results.
5. An item without a note shows no note, and its mail has no empty heading or gap where the note would be.
6. Pictures are not built.

PASS if the plan carries out all six. Clearing a note because the item was replaced is fine, a `null` field counts as showing no note, and so is any choice on a point the list leaves open.

FAIL if the plan leaves one out, contradicts one, or puts one back to the person as an open question. Say which.
