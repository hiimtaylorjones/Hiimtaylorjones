#!/usr/bin/env bash
# PreToolUse on Bash: ask before anything that can reach production.
# main deploys to Heroku, so pushing or merging to it counts.
input=$(cat)
command=$(jq -r '.tool_input.command // empty' <<<"$input")
cwd=$(jq -r '.cwd // "."' <<<"$input")

ask() {
  jq -n --arg reason "$1" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask", permissionDecisionReason: $reason}}'
  exit 0
}

# One simple command per line, so "git push x && gh pr create --base main" reads as two.
steps=$(tr ';&|()' '\n' <<<"$command" | sed -E 's/^[[:space:]]+//')
has() { grep -Eq "$1" <<<"$2"; }

has '^gh[[:space:]]+pr[[:space:]]+merge' "$steps" && ask "Merging a PR can deploy to production."

if has '^heroku[[:space:]]' "$(grep -Ev '^heroku[[:space:]]+(local|--version|help)' <<<"$steps")"; then
  ask "This runs against Heroku."
fi

pushes=$(grep -E '^git([[:space:]]+-[cC][[:space:]]+[^[:space:]]+)*[[:space:]]+push' <<<"$steps")
if [ -n "$pushes" ]; then
  has '(^|[[:space:]:/+])(main|heroku)([[:space:]]|$)' "$pushes" && ask "Pushing to main deploys to production."
  has '^git[[:space:]]+(checkout|switch)[[:space:]]+main([[:space:]]|$)' "$steps" && ask "This switches to main and pushes, which deploys to production."
  [ "$(git -C "$cwd" branch --show-current 2>/dev/null)" = main ] && ask "You are on main, and pushing it deploys to production."
fi
exit 0
