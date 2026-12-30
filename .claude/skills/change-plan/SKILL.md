---
name: change-plan
description: Turn an accepted spec into changes/<slug>/plan.md, then build it once accepted. Third step of the change process.
argument-hint: "[change slug]"
disable-model-invocation: true
---

Plan the build for `changes/$ARGUMENTS/`.

1. Read its `intent.md` and `spec.md`. If the spec is missing or not `accepted`, stop and say so.
2. Read every file you expect to change.
3. Write `plan.md` from `changes/_templates/plan.md`. Someone who never saw this conversation should be able to build from it. Name the specs that prove each behaviour.
4. Say which step is riskiest and which alternatives you rejected. Set `accepted` only when Taylor says so.

Write no application code before that. Once accepted:

- Build in the planned order. If the work departs from the plan, update `plan.md` in the same commit.
- Finish with `bin/verify` and report its result.
- Set the intent to `shipped` in the PR that completes the change.
