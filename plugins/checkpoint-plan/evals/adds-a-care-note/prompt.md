---
description: A care note on a tool library's items. The nightly stock feed erases a new column on items, and a worn-out item's replacement keeps its asset number, so a note keyed by item ends up on another tool.
max_turns: 80
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Skill, Agent, Bash, Write, Edit]
---

Formulate a checkpoint plan for care notes. The volunteers at the desk know the quirks of each item, such as "the blade guard sticks, push it back before you start", and we want to pass that on to whoever borrows it.

- An item has at most one care note: plain text, up to 500 characters. A new one replaces the old one, and we don't keep the old ones.
- Staff set it and clear it from the desk.
- Members see it when they look at the item, and in the mail they get when they borrow it. It is not in the search results.
- An item without a note shows no note, and its mail has no empty heading or gap where the note would be.
- Pictures are not part of this.

I'm away and can't answer questions. Everything I have decided is above, so treat it as settled. If something is still open, choose, and say in the plan that you chose it. The plan counts as approved once it is written.

Save it to plan.md in the root of this repo and nowhere else. Only plan: don't build any of it yet.
