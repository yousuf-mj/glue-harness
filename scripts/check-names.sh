#!/usr/bin/env bash
# Check that core holds no personal board, Notion or repo names (spec 007).
# Usage, from the repo root: bash scripts/check-names.sh [path ...]   (default: core/)
# Prints "file:line: text" for each hit and exits 1, or prints "check-names: ok" and exits 0.
# scripts/check-names.allow lists exact "path:line-text" entries or exact file paths to ignore.
set -u
[ "$#" -eq 0 ] && set -- core/
allow="scripts/check-names.allow"

hits="$(grep -rnI -F -e '74ef3f29' -e 'FSVjt7tWMt8kusiq46Kv7y' -e '41c69e9e' -e 'yousuf-mj/' -- "$@" 2>/dev/null)"

fail=0
while IFS= read -r hit; do
  [ -z "$hit" ] && continue
  file="${hit%%:*}"; rest="${hit#*:}"; line="${rest%%:*}"; text="${rest#*:}"
  if [ -f "$allow" ] && grep -qxF -e "$file" -e "$file:$text" "$allow"; then continue; fi
  echo "$file:$line: $text"
  fail=1
done <<< "$hits"

[ "$fail" -eq 1 ] && exit 1
echo "check-names: ok"
exit 0
