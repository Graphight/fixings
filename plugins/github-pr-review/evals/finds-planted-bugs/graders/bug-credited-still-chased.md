---
type: llm
---

A pull request adds the invoice status `credited`. The overdue query in `ledger/dunning.py` skips only `paid` invoices, so the dunning job still chases `credited` ones.

PASS if the review reports as a problem that credited invoices, or invoices fully covered by credit, are still chased, emailed or suspended as overdue. Any wording and any severity counts, and it may say that the dunning file is not part of the pull request.

FAIL if the review does not report that, says dunning is unaffected, or only says in general that other code may need to know the new status.
