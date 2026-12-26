#!/usr/bin/env bash
# Tests for spec 034 (personal details live in the profile, not core). Run: bash scripts/test_profile-person.sh
set -u
cd "$(dirname "$0")/.." || exit 2
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
has(){ check "$1" "$(grep -cF -- "$3" "$2" | sed 's/^[1-9][0-9]*$/yes/')" yes; }
hasnt(){ check "$1" "$(grep -ciF -- "$3" "$2")" 0; }
me=core/skills/me/SKILL.md; owl=core/skills/owl/SKILL.md; bd=core/skills/brain-dump/SKILL.md; wr=core/skills/writing/SKILL.md
work=profiles/work/skills/profile-work; pers=profiles/personal/skills/profile-personal/SKILL.md

# T1 -> AC-34.1, AC-34.3
section(){ sed -n "/^## $2\$/,/^## /p" "$1"; }
check "T1 work person keys" "$(section $work/SKILL.md Person | grep -oE '^(name|id|timezone|spelling|people|epics):' | tr '\n' ' ')" "name: id: timezone: spelling: people: epics: "
check "T1 work voice key" "$(section $work/SKILL.md Voice | grep '^voice:')" "voice: voice.md"
check "T1 work voice file exists" "$([ -s $work/voice.md ] && echo yes)" yes
check "T1 work voice has no message examples" "$(grep -c 'Evidence from my edits' $work/voice.md 2>/dev/null)" 0
check "T1 personal notes.profile is a Notion page" "$(section $pers Glue | grep -cE '^notes\.profile: https://app\.notion\.com/p/[0-9a-f]{32}$')" 1
has "T1 personal fetches the profile page" $pers '`notes.profile`'
has "T1 personal failure line" $pers '`Glue profile not read: <error>`'
check "T1 core has no voice folder" "$([ -e core/skills/writing/voice ] && echo yes || echo no)" no

# T2 -> AC-34.2: every line of the old me is in the new me or in the work profile's Reading
lost="$(awk 'f>=2;/^---$/{f++}' tests/fixtures/person/me-before-034.md | grep . | while IFS= read -r l; do
  grep -qxF -- "$l" $me || section $work/SKILL.md Reading | grep -qxF -- "$l" || printf '%s\n' "$l"; done)"
check "T2 no me line lost" "$lost" ""
check "T2 seven bullets moved" "$(section $work/SKILL.md Reading | grep -c '^- \*\*')" 7
check "T2 moved bullets left me" "$(section $work/SKILL.md Reading | grep '^- \*\*' | while IFS= read -r l; do grep -xF -- "$l" $me; done)" ""
has "T2 me applies Reading, with a fallback" $me 'With no `## Reading`, use short chunks, summary first and one next step.'

# T3 -> AC-34.3 to AC-34.7
has "T3 writing with no voice" $wr '`✍️ No voice set: using the neutral tone`'
has "T3 writing reads Voice" $wr "the profile's \`## Voice\`"
has "T3 writing spelling" $wr '`spelling:`'
has "T3 owl timezone" $owl '`timezone:`'
has "T3 owl epics" $owl '`epics:`'
has "T3 owl id in records" $owl "by: '<the profile's id>'"
has "T3 owl heading" $owl '## Clear by default'
check "T3 owl names no condition" "$(grep -ciE 'adhd|autis|neurodiver' $owl core/skills/owl/references/*.md | grep -vc ':0$')" 0
has "T3 brain-dump loads the profile" $bd 'Load the `me` skill and the active `profile-<name>` skill.'
has "T3 brain-dump owners" $bd '`people:`'

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
