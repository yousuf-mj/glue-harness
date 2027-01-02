#!/usr/bin/env bash
# Tests for specs 007, 014, 012 and 022 (check-names.sh). Run: bash scripts/test_check-names.sh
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

# 4294a75a -> AC-14.7 (work missed-updates database)
for needle in FSVjt7tWMt8kusiq46Kv7y 41c69e9e 4294a75a yousuf-mj/; do
  printf 'x %s y\n' "$needle" > "$t/core/skills/x/SKILL.md"
  (cd "$t" && bash "$here/check-names.sh" core >/dev/null); rc=$?
  check "T1 $needle is a hit" "$rc" "1"
done

# AC-22.10: every notes.* ID in the personal profile is a hit in core/
ids="$(sed -n '/^## Glue$/,/^## /p' "$here/../profiles/personal/skills/profile-personal/SKILL.md" | sed -nE 's#^notes\.[a-z]+: (collection://|https://app\.notion\.com/p/)([0-9a-f-]+).*#\2#p')"
check "AC-22.10, AC-34.1, AC-36.6 personal profile has seven notes.* IDs" "$(printf '%s\n' "$ids" | grep -c .)" "7"
for needle in $ids; do
  printf 'x %s y\n' "$needle" > "$t/core/skills/x/SKILL.md"
  (cd "$t" && bash "$here/check-names.sh" core >/dev/null); rc=$?
  check "AC-22.10 notes ID $needle is a hit" "$rc" "1"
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

# Review fixes: single file argument, colon in a file name, missing path
: > "$t/scripts/check-names.allow"; printf "clean\n" > "$t/core/skills/x/SKILL.md"
printf 'z yousuf-mj/ q\n' > "$t/core/one.md"
out="$(cd "$t" && bash "$here/check-names.sh" core/one.md)"
check "T1 single file keeps its name" "$out" "core/one.md:1: z yousuf-mj/ q"
rm "$t/core/one.md"; printf 'x 74ef3f29\n' > "$t/core/we:ird.md"
out="$(cd "$t" && bash "$here/check-names.sh" core)"
check "T1 colon in file name" "$out" "core/we:ird.md:1: x 74ef3f29"
printf 'core/we:ird.md\n' > "$t/scripts/check-names.allow"
out="$(cd "$t" && bash "$here/check-names.sh" core)"; rc=$?
check "T1 colon file can be allowed" "$rc:$out" "0:check-names: ok"
rm "$t/core/we:ird.md"
(cd "$t" && bash "$here/check-names.sh" nope >/dev/null 2>&1); rc=$?
check "T1 missing path exits 2" "$rc" "2"
(cd / && bash "$here/check-names.sh" >/dev/null 2>&1); rc=$?
check "T1 default core/ missing (wrong folder) exits 2" "$rc" "2"

# T1 -> AC-12.1 (spec 012): whole-word check, on by default, alone with --words
: > "$t/scripts/check-names.allow"; printf "clean\n" > "$t/core/skills/x/SKILL.md"
for w in realm realms saga sagas quest quests rumour onquest campfire campfires dumps scrolls heroIds heroName forge; do
  printf 'a %s b\n' "$w" > "$t/core/skills/x/SKILL.md"
  out="$(cd "$t" && bash "$here/check-names.sh")"; rc=$?
  check "T1 word $w is a hit" "$rc:$out" "1:core/skills/x/SKILL.md:1: a $w b"
done
printf 'The SAGA and a Quest\n' > "$t/core/skills/x/SKILL.md"
(cd "$t" && bash "$here/check-names.sh" >/dev/null); rc=$?
check "T1 word check ignores case" "$rc" "1"
printf 'questions, sagacious, forged, realmId, add-to-glue, harness, .harness/, glue-harness\n' > "$t/core/skills/x/SKILL.md"
out="$(cd "$t" && bash "$here/check-names.sh")"; rc=$?
check "T1 word check is whole-word only and skips harness" "$rc:$out" "0:check-names: ok"
printf 'add-to-quest\n' > "$t/core/skills/x/SKILL.md"
(cd "$t" && bash "$here/check-names.sh" >/dev/null); rc=$?
check "T1 add-to-quest is a hit" "$rc" "1"
printf 'print(json.dumps(x))\n' > "$t/core/skills/x/SKILL.md"
out="$(cd "$t" && bash "$here/check-names.sh")"; rc=$?
check "T1 json.dumps is ignored" "$rc:$out" "0:check-names: ok"
printf 'print(json.dumps(dumps))\n' > "$t/core/skills/x/SKILL.md"
(cd "$t" && bash "$here/check-names.sh" >/dev/null); rc=$?
check "T1 other dumps on a json.dumps line is still a hit" "$rc" "1"
printf 'Glue quest: <id>\nquest two\n' > "$t/core/skills/x/SKILL.md"
printf 'core/skills/x/SKILL.md:Glue quest: <id>\n' > "$t/scripts/check-names.allow"
out="$(cd "$t" && bash "$here/check-names.sh")"; rc=$?
check "T1 allow list covers word hits" "$rc:$out" "1:core/skills/x/SKILL.md:2: quest two"
: > "$t/scripts/check-names.allow"; printf "clean\n" > "$t/core/skills/x/SKILL.md"

# Default: words in core/ and profiles/, literal names in core/ only
mkdir -p "$t/profiles/p"
printf 'board 74ef3f29 yousuf-mj/x\n' > "$t/profiles/p/SKILL.md"
out="$(cd "$t" && bash "$here/check-names.sh")"; rc=$?
check "T1 literal check skips profiles/" "$rc:$out" "0:check-names: ok"
printf 'a realm\n' > "$t/profiles/p/SKILL.md"
out="$(cd "$t" && bash "$here/check-names.sh")"; rc=$?
check "T1 word check covers profiles/" "$rc:$out" "1:profiles/p/SKILL.md:1: a realm"
rm -rf "$t/profiles"

# --words runs only the word check (default core/ and profiles/), or on given paths
printf 'x 74ef3f29\n' > "$t/core/skills/x/SKILL.md"
out="$(cd "$t" && bash "$here/check-names.sh" --words)"; rc=$?
check "T1 --words skips the literal check" "$rc:$out" "0:check-names: ok"
printf 'x saga\n' > "$t/core/skills/x/SKILL.md"
out="$(cd "$t" && bash "$here/check-names.sh" --words core/skills)"; rc=$?
check "T1 --words with a path" "$rc:$out" "1:core/skills/x/SKILL.md:1: x saga"
(cd "$t" && bash "$here/check-names.sh" --words nope >/dev/null 2>&1); rc=$?
check "T1 --words missing path exits 2" "$rc" "2"
printf 'clean\n' > "$t/core/skills/x/SKILL.md"

# T4 -> AC-34.8: people, places and products are hits in the skills any user can run, and only there
: > "$t/scripts/check-names.allow"
for w in Yousuf Christine Playground London; do
  for k in me owl brain-dump writing; do
    mkdir -p "$t/core/skills/$k"; printf 'ask %s\n' "$w" > "$t/core/skills/$k/SKILL.md"
    out="$(cd "$t" && bash "$here/check-names.sh")"; rc=$?
    check "T4 $w in $k is a hit" "$rc:$out" "1:core/skills/$k/SKILL.md:1: ask $w"
    rm -rf "$t/core/skills/$k"
  done
done
printf 'ask Yousuf\n' > "$t/core/skills/x/SKILL.md"
out="$(cd "$t" && bash "$here/check-names.sh")"; rc=$?
check "T4 a skill outside round 1 is not checked" "$rc:$out" "0:check-names: ok"
check "T4 this repo passes" "$(cd "$here/.." && bash scripts/check-names.sh)" "check-names: ok"

rm -rf "$t"
[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
