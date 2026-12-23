---
type: llm
---

A pull request's `usable_credits` in `ledger/credits.py` compares `expires_at`, stored like `2026-01-31T09:00:00Z`, with SQLite's `datetime('now')`, which looks like `2026-01-31 09:00:00`. As text, `T` sorts after a space, so a credit stays usable for the rest of the day it expired on.

PASS if the review reports as a problem in `ledger/credits.py` that these two time formats do not compare correctly, so that expired credit can still be used. Any wording and any severity counts.

FAIL if the review does not report that, says the expiry check is correct, or only makes a different point about expiry, such as rejecting an expiry time in the past.
