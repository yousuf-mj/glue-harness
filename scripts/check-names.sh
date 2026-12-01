#!/usr/bin/env bash
# Check that core holds no personal board, Notion or repo names (specs 007, 014).
# Usage, from the repo root: bash scripts/check-names.sh [path ...]   (default: core/)
# Prints "file:line: text" for each hit and exits 1, or prints "check-names: ok" and exits 0.
# A path that doesn't exist prints "check-names: no such path: <path>" and exits 2.
# scripts/check-names.allow lists exact "path:line-text" entries or exact file paths to ignore.
set -u
[ "$#" -eq 0 ] && set -- core/
allow="scripts/check-names.allow"

for p in "$@"; do
  [ -e "$p" ] || { echo "check-names: no such path: $p" >&2; exit 2; }
done

fail=0
# -H always names the file; --null ends the file name with NUL so names with ":" split cleanly.
# (--null, not -Z: on BSD/macOS grep -Z means decompress, and nothing is found.)
while IFS= read -r -d '' file && IFS= read -r rest; do
  line="${rest%%:*}"; text="${rest#*:}"
  if [ -f "$allow" ] && grep -qxF -e "$file" -e "$file:$text" "$allow"; then continue; fi
  echo "$file:$line: $text"
  fail=1
done < <(grep -rnIH --null -F -e '74ef3f29' -e 'FSVjt7tWMt8kusiq46Kv7y' -e '41c69e9e' -e '4294a75a' -e 'yousuf-mj/' -- "$@")

[ "$fail" -eq 1 ] && exit 1
echo "check-names: ok"
exit 0
