#!/usr/bin/env bash
# Check that core holds no personal board, Notion or repo names (specs 007, 014, 022),
# and that core and profiles hold no old game words (spec 012) or the retired
# goldfish and elephant metaphor (spec 016).
# Also that me, owl, brain-dump and writing name no person, product or place (spec 034).
# Usage, from the repo root:
#   bash scripts/check-names.sh [path ...]          both checks on the paths
#                                                   (default: literal names in core/, words in core/ and profiles/)
#   bash scripts/check-names.sh --words [path ...]  only the word check (default: core/, and profiles/ if present)
# Prints "file:line: text" for each hit and exits 1, or prints "check-names: ok" and exits 0.
# A path that doesn't exist prints "check-names: no such path: <path>" and exits 2.
# scripts/check-names.allow lists exact "path:line-text" entries or exact file paths to ignore.
# The word check is case-insensitive and whole-word, and ignores json.dumps. "harness" is not checked.
set -u
allow="scripts/check-names.allow"
people='yousuf|christine|playground|london'   # spec 034: not in the skills any user can run
people_files='(^|/)core/skills/(me|owl|brain-dump|writing)/'
words='realms?|sagas?|quests?|rumour|onquest|campfires?|dumps|scrolls|heroIds|heroName|forge|goldfish|elephant'

literal=1
if [ "${1:-}" = "--words" ]; then literal=0; shift; fi

if [ "$#" -eq 0 ]; then
  lit_paths=(core/)
  word_paths=(core/)
  [ -e profiles/ ] && word_paths+=(profiles/)
else
  lit_paths=("$@")
  word_paths=("$@")
fi

for p in "${word_paths[@]}" ; do
  [ -e "$p" ] || { echo "check-names: no such path: $p" >&2; exit 2; }
done
if [ "$literal" -eq 1 ]; then
  for p in "${lit_paths[@]}"; do
    [ -e "$p" ] || { echo "check-names: no such path: $p" >&2; exit 2; }
  done
fi

fail=0
# report <kind>: reads grep output and prints hits not in the allow list.
# -H always names the file; --null ends the file name with NUL so names with ":" split cleanly.
# (--null, not -Z: on BSD/macOS grep -Z means decompress, and nothing is found.)
report(){
  local kind="$1" file rest line text
  while IFS= read -r -d '' file && IFS= read -r rest; do
    line="${rest%%:*}"; text="${rest#*:}"
    if [ "$kind" = words ]; then
      # json.dumps is Python, not a game word: drop it and look again.
      printf '%s\n' "${text//json.dumps/}" | grep -qiwE -e "$words" || continue
    fi
    if [ "$kind" = people ]; then printf '%s\n' "$file" | grep -qE -e "$people_files" || continue; fi
    if [ -f "$allow" ] && grep -qxF -e "$file" -e "$file:$text" "$allow"; then continue; fi
    echo "$file:$line: $text"
    fail=1
  done
}

if [ "$literal" -eq 1 ]; then
  report literal < <(grep -rnIH --null -F -e '74ef3f29' -e 'FSVjt7tWMt8kusiq46Kv7y' -e '41c69e9e' -e '4294a75a' -e '43169e9e' -e '44269e9e' -e '44969e9e' -e 'yousuf-mj/' -- "${lit_paths[@]}")
  report people < <(grep -rnIH --null -iwE -e "$people" -- "${lit_paths[@]}")
fi
report words < <(grep -rnIH --null -iwE -e "$words" -- "${word_paths[@]}")

[ "$fail" -eq 1 ] && exit 1
echo "check-names: ok"
exit 0
