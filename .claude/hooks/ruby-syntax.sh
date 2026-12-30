#!/usr/bin/env bash
# PostToolUse on Edit/Write: report Ruby syntax errors straight away.
file=$(jq -r '.tool_input.file_path // empty')
case "$file" in
  *.rb) ;;
  *) exit 0 ;;
esac
output=$(ruby -c "$file" 2>&1) || { echo "$output" >&2; exit 2; }
exit 0
