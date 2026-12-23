---
type: llm
---

Read the whole review and find what it says about `credit_refusals`, the table that records a customer trying to use credit they do not have.

PASS if the review reports as a problem that this record is lost, rolled back, or never saved when the request fails. Any wording and any severity counts, including one item in a list of several bugs.

FAIL if the review does not report that, says refusals are recorded correctly, or only makes a different point about `credit_refusals`, such as a missing index or duplicate rows.
