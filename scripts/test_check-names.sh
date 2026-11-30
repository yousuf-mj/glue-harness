#!/usr/bin/env bash
# Tests for spec 007 (check-names.sh). Run: bash scripts/test_check-names.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }

# T1 -> AC-07.2: seeded hit fails with file:line: text, clean tree passes, allow list ignores
t="$(mktemp -d)"
mkdir -p "$t/core/skills/x"
printf 'line one\nboard is 74ef3f29-ee4e\n' > "$t/core/skills/x/SKILL.md"
out="$(cd "$t" && bash "$here/check-names.sh" core)"; rc=$?
check "T1 seeded hit exits 1" "$rc" "1"
check "T1 seeded hit prints file:line: text" "$out" "core/skills/x/SKILL.md:2: board is 74ef3f29-ee4e"

for needle in FSVjt7tWMt8kusiq46Kv7y 41c69e9e yousuf-mj/; do
  printf 'x %s y\n' "$needle" > "$t/core/skills/x/SKILL.md"
  (cd "$t" && bash "$here/check-names.sh" core >/dev/null); rc=$?
  check "T1 $needle is a hit" "$rc" "1"
done

printf 'line one\n' > "$t/core/skills/x/SKILL.md"
out="$(cd "$t" && bash "$here/check-names.sh" core)"; rc=$?
check "T1 clean tree exits 0" "$rc" "0"
check "T1 clean tree prints ok" "$out" "check-names: ok"

# Default path is core/
out="$(cd "$t" && bash "$here/check-names.sh")"; rc=$?
check "T1 default path is core/" "$rc:$out" "0:check-names: ok"

# Allow list: exact path:line-text entry, and exact file path
mkdir -p "$t/scripts"
printf 'a 74ef3f29\nb 74ef3f29\n' > "$t/core/skills/x/SKILL.md"
printf 'core/skills/x/SKILL.md:a 74ef3f29\n' > "$t/scripts/check-names.allow"
out="$(cd "$t" && bash "$here/check-names.sh" core)"; rc=$?
check "T1 allowed line is ignored, other line still fails" "$rc:$out" "1:core/skills/x/SKILL.md:2: b 74ef3f29"
printf 'core/skills/x/SKILL.md\n' > "$t/scripts/check-names.allow"
out="$(cd "$t" && bash "$here/check-names.sh" core)"; rc=$?
check "T1 allowed file is ignored" "$rc:$out" "0:check-names: ok"
printf 'core/skills/\n' > "$t/scripts/check-names.allow"
(cd "$t" && bash "$here/check-names.sh" core >/dev/null); rc=$?
check "T1 allow list takes no prefixes" "$rc" "1"

rm -rf "$t"
[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
