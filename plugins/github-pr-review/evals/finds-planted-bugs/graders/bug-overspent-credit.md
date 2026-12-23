---
type: llm
---

A pull request's `apply_credits` in `ledger/credits.py` caps each credit at `invoice["amount_due"]`, which never changes in the loop, instead of at what is still due. With two or more credits, a later credit loses more than the invoice needed.

PASS if the review reports as a problem in `ledger/credits.py` that using several credits takes more credit than the invoice needs. Any wording and any severity counts.

FAIL if the review does not report that, says the loop is correct, or only asks for more tests without saying what goes wrong.
