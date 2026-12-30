---
name: change-intent
description: Capture an idea for the site as changes/<slug>/intent.md. First step of the change process.
argument-hint: "[the idea, in plain words]"
disable-model-invocation: true
---

Turn this idea into an intent: $ARGUMENTS

1. Read "Change process" in AGENTS.md. If the idea is small enough to skip it, say so and stop.
2. Ask Taylor about whatever is unclear: the problem, who it affects, what must not break, what success looks like. Keep it to the questions that matter. Don't discuss implementation yet.
3. Write `changes/<slug>/intent.md` from `changes/_templates/intent.md`, using Taylor's own words where you can. Set the status to `draft`. The repo is public, so leave out anything private.
4. Show it and ask for corrections. Set `accepted` only when Taylor says so.

Stop there. The next step is `/change-spec <slug>`.
