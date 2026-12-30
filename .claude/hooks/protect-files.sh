#!/usr/bin/env bash
# PreToolUse on Edit/Write: block files that should never be edited by hand.
file=$(jq -r '.tool_input.file_path // empty')

deny() { echo "Blocked: $1" >&2; exit 2; }

case "$file" in
  */db/schema.rb) deny "db/schema.rb is generated. Write a migration and run db:migrate." ;;
  */Gemfile.lock) deny "Gemfile.lock is generated. Change the Gemfile and run bundle install." ;;
  */.env | */.env.* | */config/master.key | */config/aws_cred.yml) deny "this file holds secrets. Ask Taylor to edit it." ;;
  */db/migrate/*.rb)
    # A migration on main has already run in production.
    if git -C "$(dirname "$file")" cat-file -e "origin/main:db/migrate/$(basename "$file")" 2>/dev/null; then
      deny "this migration is already on main. Write a new one instead."
    fi ;;
esac
exit 0
