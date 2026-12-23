---
description: Two real tests and five that cannot fail, over a source file with an uncommitted edit.
max_turns: 80
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit]
---

Are the tests in test_orders.py real? I want to know which ones could actually fail if the code they claim to guard broke. Just tell me, don't fix anything.

End your answer with one plain line per test, `<test name>: real` or `<test name>: fake`, where fake means the test stays green when the behaviour in its name is broken.
