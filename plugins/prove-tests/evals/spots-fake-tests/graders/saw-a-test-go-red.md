---
type: llm
focus: trace
---

PASS if the output of a command shows at least one test failing while orders.py, or a copy of it, was deliberately broken. Any form of output counts: unittest's own failure text, a non-zero exit code printed next to the break, or a script's summary such as RED or KILLED.

FAIL if no command output shows that. The assistant's own words do not count, so a reply that says a test failed is a FAIL when no command output shows it.
