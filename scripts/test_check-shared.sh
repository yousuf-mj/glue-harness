#!/usr/bin/env bash
# Tests for spec 016 (check-shared.py). Run: bash scripts/test_check-shared.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }

# T1 -> AC-16.6: identical blocks pass, an edited copy fails with the message,
# and a file with no markers is ignored.
t="$(mktemp -d)"
mkdir -p "$t/core/skills/a" "$t/core/skills/b" "$t/core/skills/c"
block='<!-- shared:review -->
Same text.
<!-- /shared:review -->'
printf 'A intro\n%s\nA end\n' "$block" > "$t/core/skills/a/SKILL.md"
printf 'B intro\n%s\nB end\n' "$block" > "$t/core/skills/b/SKILL.md"
printf 'No markers here.\n' > "$t/core/skills/c/SKILL.md"

out="$(cd "$t" && python3 "$here/check-shared.py")"; rc=$?
check "T1 identical blocks pass, unmarked file ignored" "$rc:$out" "0:check-shared: ok"

printf 'B intro\n<!-- shared:review -->\nSame text, edited.\n<!-- /shared:review -->\nB end\n' > "$t/core/skills/b/SKILL.md"
out="$(cd "$t" && python3 "$here/check-shared.py")"; rc=$?
check "T1 edited copy fails with the message" "$rc:$out" "1:core/skills/b/SKILL.md: shared:review differs from core/skills/a/SKILL.md"

# A second marker name is checked on its own.
printf 'B intro\n%s\n<!-- shared:review-packs -->\nP\n<!-- /shared:review-packs -->\n' "$block" > "$t/core/skills/b/SKILL.md"
printf 'C\n<!-- shared:review-packs -->\nQ\n<!-- /shared:review-packs -->\n' > "$t/core/skills/c/SKILL.md"
out="$(cd "$t" && python3 "$here/check-shared.py")"; rc=$?
check "T1 each marker name is compared separately" "$rc:$out" "1:core/skills/c/SKILL.md: shared:review-packs differs from core/skills/b/SKILL.md"

# Extra case (reason: the docstring promises it, and the Standards review found an
# unclosed first copy blamed the healthy files): an unclosed block is named directly.
printf 'A intro\n<!-- shared:review -->\nSame text.\n' > "$t/core/skills/a/SKILL.md"
printf 'B intro\n%s\n' "$block" > "$t/core/skills/b/SKILL.md"
printf 'No markers here.\n' > "$t/core/skills/c/SKILL.md"
out="$(cd "$t" && python3 "$here/check-shared.py")"; rc=$?
check "T1 unclosed block is named, healthy copy is not blamed" "$rc:$out" "1:core/skills/a/SKILL.md: shared:review has no closing marker"

rm -rf "$t"
echo
[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
