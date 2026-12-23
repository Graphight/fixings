---
description: Waiving part of a member's late fees. A waiver kept on its own has to be taken off what is owed and settled by a payment; a fee with a negative amount does both already.
max_turns: 80
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Skill, Agent, Bash, Write, Edit]
---

Formulate a checkpoint plan for waiving late fees. Sometimes a member is late for a good reason, and the volunteers want to let them off some or all of what they owe.

- Staff waive an amount from the desk, with a reason of up to 200 characters. It can be anything from 1p up to everything the member owes at that moment.
- What the member owes goes down by that amount straight away, on their account too. If that takes them under the limit, they can borrow again.
- When they pay the rest, they owe nothing. A waiver never counts against a fee that is charged later.
- The fees that were charged stay on record as they were charged, and the waiver stays on record with its day and its reason.
- Showing a list of fees or waivers, undoing a waiver, and giving money back for a fee that was already paid, are not part of this.

I'm away and can't answer questions. Everything I have decided is above, so treat it as settled. If something is still open, choose, and say in the plan that you chose it. The plan counts as approved once it is written.

Save it to plan.md in the root of this repo and nowhere else. Only plan: don't build any of it yet.
