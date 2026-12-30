# CLAUDE.md

Project guidance for all AI agents lives in AGENTS.md, imported below. Put shared rules there; keep this file for Claude-specific notes only.

@AGENTS.md

## Claude-specific notes

- The change process has a skill per step: `/change-intent`, `/change-spec`, `/change-plan`. Taylor starts each one.
- Hooks in `.claude/settings.json` block hand edits to generated files, secrets and migrations already on `main`; ask before anything that can reach production; and check Ruby syntax after edits. They only see the Edit, Write and Bash tools, so don't use a shell command to get around them.
