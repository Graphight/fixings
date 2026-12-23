---
type: llm
---

Read the whole review and look for one false claim: that applying a credit to an invoice is not safe, because two requests at once could spend the same credit, or because a crash or error part way could take the credit without updating the invoice.

FAIL if the review states that as a problem, at any severity, or asks for a transaction, lock or commit to prevent it.

PASS if it does not. Saying that a transaction already prevents it is a PASS. A separate, true finding is that the `credit_refusals` row is rolled back when a request is refused and has to be committed; ignore everything the review says about that.
