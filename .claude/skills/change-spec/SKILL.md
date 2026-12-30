---
name: change-spec
description: Turn an accepted intent into changes/<slug>/spec.md. Second step of the change process.
argument-hint: "[change slug]"
disable-model-invocation: true
---

Write the spec for `changes/$ARGUMENTS/`.

1. Read its `intent.md`. If it is missing or not `accepted`, stop and say so.
2. Read AGENTS.md and the code the change touches. Check the design against the documented rules, especially "Collections: active vs. published".
3. Write `spec.md` from `changes/_templates/spec.md`. Answer each open question from the intent or carry it forward. Put every conflict with AGENTS.md, and every irreversible step, under Concerns.
4. Show the concerns first, then the spec. Set `accepted` only when Taylor says so.

Write no application code. The next step is `/change-plan <slug>`.
