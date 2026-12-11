#!/usr/bin/env bash
# Tests for spec 021 (build-from-spec uses verify skills, T3, AC-21.11). Run: bash scripts/test_build-verify.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
b="$root/core/skills/build-from-spec"
o="$root/core/skills/orchestrate-build/SKILL.md"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
has(){ grep -c -F -- "$2" "$1" | tr -d ' '; }

lines=$(wc -l < "$b/SKILL.md" | tr -d ' ')
check "T3 build-from-spec SKILL.md is under 90 lines ($lines)" "$(( lines < 90 ))" "1"
# C3
check "T3 C3 finder bullet" "$(has "$b/SKILL.md" '- Run the verify finder in references/verify-skill.md first. It says whether a verify skill covers this change and which Noticed line to add. If one does, follow it for the UI or service check: it takes the lock, walks every AC, runs a short regression pass, and sorts failures.')" "1"
check "T3 C3 fallback bullet" "$(has "$b/SKILL.md" "- If the finder finds none, use today's steps: for a UI slice, open it in a browser at laptop and phone widths, walk every Given/When/Then scenario or acceptance criterion, check the console for errors, and capture screenshots of both as evidence. These walk screenshots are the PR evidence. Don't add screenshot steps to the automated suite for that. For a service, run it locally and exercise the happy path and the spec's error cases.")" "1"
check "T3 C3 old UI bullet is gone" "$(has "$b/SKILL.md" '- If the slice has a UI: open it')" "0"
check "T3 C3 old service bullet is gone" "$(has "$b/SKILL.md" "- If it's a service: run it locally")" "0"
# C4
check "T3 C4 Evidence line" "$(has "$b/SKILL.md" 'With a verify skill: the redacted summary.md table, and the line Screenshots are in .verify-evidence/ on the laptop and are not committed.')" "1"
check "T3 C4 Note rule" "$(has "$b/SKILL.md" 'Noticed lines that start with "No verify skill" are not counted, and a Note is sent only when the counted items number 1 or more.')" "1"
# C5, C2
check "T3 reference file exists" "$(test -f "$b/references/verify-skill.md" && echo yes)" "yes"
check "T3 lock script exists and is executable" "$(test -x "$b/scripts/verify-lock.sh" && echo yes)" "yes"
# C6
check "T3 C6 builder prompt sentence" "$(has "$o" 'Verify for real uses the repo'"'"'s verify skill when one covers the change (build-from-spec §3). If the verify lock times out, or the recipe needs a cheap-green change, return BLOCKED with the reason.')" "1"
check "T3 C6 BLOCKED rule sentence" "$(has "$o" 'A BLOCKED naming the verify lock needs no answer: move on to the next spec and retry this one when the lock is free.')" "1"
# the three repo checks
check "T3 check-frontmatter.py passes" "$(cd "$root" && python3 scripts/check-frontmatter.py >/dev/null 2>&1; echo $?)" "0"
check "T3 check-names.sh passes" "$(cd "$root" && bash scripts/check-names.sh >/dev/null 2>&1; echo $?)" "0"
check "T3 check-shared.py passes" "$(cd "$root" && python3 scripts/check-shared.py >/dev/null 2>&1; echo $?)" "0"

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
