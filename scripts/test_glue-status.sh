#!/usr/bin/env bash
# Tests for spec 028 (glue status). Run: bash scripts/test_glue-status.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/.." && pwd)"
s="$root/core/hooks/glue_status.py"
fx="$root/tests/fixtures/glue-status"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
maxlen(){ python3 -c 'import sys; print(max([len(l) for l in sys.stdin.read().splitlines()] or [0]))'; }
sum(){ (cd "$1" && find . -type f | LC_ALL=C sort | xargs sha256sum | sha256sum | cut -c1-16); }
run(){ python3 -I -S "$s" "$@" 2>&1; }
section(){ printf '%s\n' "$1" | awk -v h="$2" 'index($0,h)==1{on=1} on&&/^## /&&index($0,h)!=1{on=0} on'; }
before="$(sum "$fx")"

# T1 -> AC-28.1: version line, runs under python3 -I -S (stdlib only)
check "T1 line 2 is the version line" "$(sed -n 2p "$s" 2>/dev/null)" "# glue-scripts-version: 0.3.0"
out="$(run "$fx" --today 2026-12-10)"; rc=$?
check "T1 python3 -I -S run exits 0" "$rc" "0"
check "T1 first line" "$(printf '%s\n' "$out" | head -1)" "Glue status · 2026-12-10 · $fx"

# T2 -> AC-28.2: newest 15 open lines newest first, then …and 5 more, no [x]
long="- 2026-12-10 · Idea: long line $(printf 'x%.0s' $(seq 1 128))…"
want_inbox="## Inbox: 20 open (newest 15)
- 2026-12-10 · Idea: open item 20
- 2026-12-10 · Idea: open item 19
$long
- 2026-12-10 · Idea: open item 17
- 2026-12-10 · Idea: open item 16
- 2026-12-10 · Idea: open item 15
- 2026-12-10 · Idea: open item 14
- 2026-12-10 · Idea: open item 13
- 2026-12-10 · Idea: open item 12
- 2026-12-10 · Idea: open item 11
- 2026-12-10 · Idea: open item 10
- 2026-12-09 · Idea: open item 09
- 2026-12-08 · Idea: open item 08
- 2026-12-07 · Idea: open item 07
- 2026-12-06 · Idea: open item 06
…and 5 more"
check "T2 inbox section" "$(section "$out" "## Inbox")" "$want_inbox"
check "T2 no ticked line" "$(printf '%s\n' "$out" | grep -ciE 'done item|^- \[x\]')" "0"

# T3 -> AC-28.3: last 12 non-empty ## Log lines and the count
want_journal="## Journal 2026-12-10: 20 lines (last 12)
- 11:15 log line 09
- 11:30 log line 10
- 11:45 log line 11
- 12:00 log line 12
- 12:15 log line 13
- 12:30 log line 14
- 12:45 log line 15
- 13:00 log line 16
- 13:15 log line 17
- 13:30 log line 18
- 13:45 log line 19
- 14:00 log line 20"
check "T3 journal section" "$(section "$out" "## Journal")" "$want_journal"

# T4 -> AC-28.4: latest focus by Owl's rule across .json and .md, parked, Outcome
want_owl="## Owl focus: Glue status script · parked · budget 60 min · started 11:40
Outcome: Parked for lunch; tests half written"
check "T4 owl section" "$(section "$out" "## Owl focus")" "$want_owl"
t="$(mktemp -d)"; cp -R "$fx/." "$t/"
printf -- '---\ndate: 2026-12-11\nfocus: "Tomorrow md focus"\nbudget: 25\nstartedAt: "2026-12-11T08:05:00+00:00"\nstatus: active\noutcome: null\n---\n' > "$t/owl/focus-2026-12-11-1.md"
check "T4 .md focus wins on a later date, active has no Outcome" "$(section "$(run "$t" --today 2026-12-10)" "## Owl focus")" "## Owl focus: Tomorrow md focus · active · budget 25 min · started 08:05"
rm -f "$t/owl/focus-2026-12-11-1.md"
printf -- '---\nfocus: "Same N, later start"\nbudget: 5\nstartedAt: "2026-12-10T12:45:00+00:00"\nstatus: switched\noutcome: "Switched to 029"\n---\n' > "$t/owl/focus-2026-12-10-2.md"
check "T4 same date and N: later startedAt wins" "$(section "$(run "$t" --today 2026-12-10)" "## Owl focus" | head -1)" "## Owl focus: Same N, later start · switched · budget 5 min · started 12:45"

# T5 -> AC-28.5: newest hand-off and its next step
want_hand='## Hand-off: handoff/2026-12-10-1230.md
Next step: Run `bash scripts/test_glue-status.sh`, then make T4 pass.'
check "T5 hand-off section" "$(section "$out" "## Hand-off")" "$want_hand"
h="$(mktemp -d)"; mkdir -p "$h/handoff"
printf '## Next step\nFirst one.\n## Next step, again\nSecond one.\n' > "$h/handoff/2026-12-10-0900.md"
printf '## Next step\nStale readme.\n' > "$h/handoff/README.md"
check "T5 only the first next-step heading" "$(section "$(run "$h" --today 2026-12-10)" "## Hand-off" | tail -1)" "Next step: First one."

# T6 -> AC-28.6: empty folder, missing folder, malformed focus, exit 0, fixture unchanged
e="$(mktemp -d)"
o="$(run "$e" --today 2026-12-10)"; rc=$?
check "T6 empty folder exit 0" "$rc" "0"
check "T6 empty folder sections" "$(printf '%s\n' "$o" | grep '^## ')" "## Inbox: no inbox.md
## Journal 2026-12-10: no file
## Owl focus: none
## Hand-off: none"
o="$(run "$e/nope" --today 2026-12-10)"; rc=$?
check "T6 missing folder exit 0" "$rc" "0"
check "T6 missing folder prints one line" "$o" "Glue folder not found: $e/nope"
rm -f "$t/owl/focus-2026-12-10-2.md"
printf '{"focus": "broken",' > "$t/owl/focus-2026-12-10-3.json"
o="$(run "$t" --today 2026-12-10)"; rc=$?
check "T6 malformed focus exit 0" "$rc" "0"
check "T6 malformed focus prints unreadable" "$(printf '%s\n' "$o" | grep -c 'unreadable owl/focus-2026-12-10-3.json')" "1"
check "T6 other sections still print" "$(printf '%s\n' "$o" | grep -c '^## Hand-off: handoff/2026-12-10-1230.md$')" "1"
mkdir "$t/handoff/2026-12-11-0900.md"; printf 'no heading here\n' > "$t/handoff/2026-12-11-0800.md"
check "T6 hand-off without next step" "$(section "$(run "$t" --today 2026-12-10)" "## Hand-off")" "## Hand-off: handoff/2026-12-11-0800.md
Next step: not found in file"
o="$(run "$fx" --today not-a-date)"; rc=$?
check "T6 bad --today exits 0" "$rc" "0"
check "T6 fixture unchanged" "$(sum "$fx")" "$before"

# T7 -> AC-28.7: line lengths, line count, wall time
check "T7 no line over 160 characters" "$(printf '%s\n' "$out" | grep -v '^Next step: ' | maxlen)" "160"
b="$(mktemp -d)"; mkdir -p "$b/handoff" "$b/journal"
{ printf '## One next step\n'; printf 'y%.0s' $(seq 1 400); printf '\n'; } > "$b/handoff/2026-12-10-0000.md"
{ printf '## Log\n'; for i in $(seq 1 40); do printf -- '- %s\n' "$(printf 'z%.0s' $(seq 1 300))"; done; } > "$b/journal/2026-12-10.md"
ob="$(run "$b" --today 2026-12-10)"
check "T7 next step cut at 300" "$(printf '%s\n' "$ob" | grep '^Next step: ' | maxlen)" "300"
check "T7 long journal lines cut at 160" "$(printf '%s\n' "$ob" | grep -v '^Next step: ' | maxlen)" "160"
check "T7 at most 50 lines" "$(printf '%s\n' "$out" | awk 'END{print (NR <= 50)}')" "1"
t0="$(python3 -c 'import time; print(time.time())')"; run "$fx" --today 2026-12-10 >/dev/null
check "T7 under 1 second" "$(python3 -c "import time; print(time.time() - $t0 < 1)")" "True"

# T8 -> AC-28.8: me and add-to-glue use the script; version string matches line 2
me="$root/core/skills/me/SKILL.md"; atg="$root/core/skills/add-to-glue/SKILL.md"
ver="$(sed -n 2p "$s" 2>/dev/null)"
check "T8 me names glue_status.py" "$(grep -c 'glue_status.py' "$me")" "1"
check "T8 me covers pick up handoff" "$(grep -ci 'pick up handoff' "$me")" "1"
check "T8 me carries the exact version string" "$(grep -cF "$ver" "$me")" "1"
check "T8 me version string is the spec's" "$ver" "# glue-scripts-version: 0.3.0"
# The me shell line itself: copies once, runs, and creates nothing when the folder is missing
line="$(grep -F 'S="$D/glue_status.py"' "$me" | sed 's/^ *//')"
r="$(mktemp -d)"; G="$r/g"; mkdir "$G"; D="$G/.glue"; C="$root/core"
check "T8 me line runs the copy" "$(eval "$line" | head -1)" "Glue status · $(python3 -I -S "$s" "$G" | head -1 | cut -d' ' -f4) · $G"
check "T8 me line copied the script" "$(sed -n 2p "$D/glue_status.py")" "$ver"
G="$r/missing"; D="$G/.glue"
check "T8 me line, missing folder" "$(eval "$line")" "Glue folder not found: $r/missing"
check "T8 me line creates nothing" "$([ -e "$r/missing" ] && echo yes || echo no)" "no"
check "T8 add-to-glue step 6 uses the run" "$(grep '^6\. ' "$atg" | grep -c 'glue_status.py')" "1"

# T9 -> AC-28.9: owl, journal and plugin.json unchanged; CHANGELOG ends with ## Unreleased
check "T9 owl, journal, plugin.json unchanged" "$(cd "$root" && git diff --name-only origin/main -- core/skills/owl core/skills/journal core/.claude-plugin/plugin.json)" ""
check "T9 last CHANGELOG heading" "$(grep '^## ' "$root/CHANGELOG.md" | tail -1)" "## Unreleased"
check "T9 Unreleased names spec 028" "$(sed -n '/^## Unreleased$/,$p' "$root/CHANGELOG.md" | grep -c 'Spec 028')" "1"

echo; [ "$fails" = 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
