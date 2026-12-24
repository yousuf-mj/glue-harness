#!/usr/bin/env bash
# Tests for specs 031 and 033 (board page on the laptop). Run: bash scripts/test_glue-board.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/.." && pwd)"
s="$root/core/hooks/glue_board.py"
fx="$root/tests/fixtures/glue-board"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
has(){ grep -cF -- "$2" "$1" 2>/dev/null || true; }
run(){ python3 -I -S "$s" "$@" 2>&1; }
# Each test runs on a copy, so the fixture never gets a board.html.
copy(){ local t; t="$(mktemp -d)/g"; cp -r "$fx" "$t"; echo "$t"; }

# T1 -> AC-31.1: writes board.html, one stdout line, exit 0, version line
g="$(copy)"; out="$(run "$g")"; rc=$?
check "T1 exit 0" "$rc" "0"
check "T1 stdout line" "$out" "Board written: $g/board.html"
check "T1 board.html exists" "$([ -f "$g/board.html" ] && echo yes || echo no)" "yes"
check "T1 line 2 is the version line" "$(sed -n 2p "$s" 2>/dev/null)" "# glue-scripts-version: 0.4.2"

# T2 -> AC-31.2: missing folder: one line, nothing created, exit 0
r="$(mktemp -d)"; out="$(run "$r/missing")"; rc=$?
check "T2 exit 0" "$rc" "0"
check "T2 stdout line" "$out" "Glue folder not found: $r/missing"
check "T2 nothing created" "$([ -e "$r/missing" ] && echo yes || echo no)" "no"
# Any other failure: "Board not written: <error>", exit 0
ro="$(copy)"; mkdir "$ro/board.html"; out="$(run "$ro")"; rc=$?
check "T2 other failure exit 0" "$rc" "0"
check "T2 other failure line" "$(printf '%s\n' "$out" | cut -c1-19)" "Board not written: "
lone="$(mktemp -d)"; cp "$s" "$lone/"; lg="$(copy)"; out="$(python3 -I -S "$lone/glue_board.py" "$lg" 2>&1)"; rc=$?
check "T2 no glue_status.py beside it: exit 0" "$rc" "0"
check "T2 no glue_status.py beside it: one line" "$(printf '%s\n' "$out" | cut -c1-19)" "Board not written: "

# T3 -> AC-31.3, AC-31.4: latest focus by Owl's rule, pill, budget, start; next step; empty states
b="$g/board.html"
check "T3 focus text" "$(has "$b" '>Glue status script<')" "1"
check "T3 pill" "$(has "$b" '>Parked<')" "1"
check "T3 budget" "$(has "$b" 'of 60 min')" "1"
check "T3 started" "$(has "$b" 'Started 11:40')" "1"
check "T3 closed focus used = checkedAt - startedAt" "$(has "$b" '>50<')" "1"
check "T3 closed focus outcome" "$(has "$b" 'Outcome: Parked for lunch; tests half written')" "1"
check "T3 older focus not shown" "$(has "$b" 'Spec 027 Owl journal')" "0"
check "T3 next step" "$(has "$b" 'Run `bash scripts/test_glue-status.sh`, then make T4 pass.')" "1"
check "T3 old next step not shown" "$(has "$b" 'Old step that must not show.')" "0"
e="$(mktemp -d)"; run "$e" >/dev/null
check "T3 empty: no focus" "$(has "$e/board.html" 'No focus set')" "1"
check "T3 empty: no hand-off" "$(has "$e/board.html" 'No hand-off yet')" "1"
check "T3 empty: no to-dos" "$(has "$e/board.html" 'No open to-dos')" "1"
n="$(copy)"; printf '# Notes only\n\nNo step here.\n' > "$n/handoff/2026-12-11-0900.md"; run "$n" >/dev/null
check "T3 hand-off without a next step reads as glue_status does" "$(has "$n/board.html" '>not found in file<')" "1"

# T4 -> AC-31.5, replaced by AC-33.3: lines with no (todo), priority or (idea) go to the Glue log;
# ticked lines never show; the date shows once, on the right
check "T4 header counts to-dos only" "$(has "$b" 'To do · 0')" "1"
check "T4 no to-dos" "$(has "$b" 'No open to-dos')" "1"
check "T4 log header" "$(has "$b" 'Glue log · 20')" "1"
check "T4 log rows" "$(grep -c 'class="row log"' "$b")" "20"
check "T4 newest first" "$(grep -o 'open item [0-9]*' "$b" | head -3 | tr '\n' ',')" "open item 20,open item 19,open item 17,"
check "T4 no ticked line" "$(has "$b" 'done item')" "0"
check "T4 date on the right" "$(has "$b" '<span class="date">10 Dec</span>')" "11"
check "T4 date shown once, not in the text" "$(has "$b" '2026-12-10 ·')" "0"
o="$(copy)"; for i in 21 22 23 24 25 26 27 28 29 30 31; do printf -- '- 2026-12-11 · Idea: open item %s\n' "$i" >> "$o/inbox.md"; done; run "$o" >/dev/null
check "T4 at most 30 log lines shown" "$(grep 'class="row log"' "$o/board.html" | grep -vc ' hidden>')" "30"
check "T4 overflow line" "$(has "$o/board.html" 'and 1 more in inbox.md')" "1"

# T5 -> AC-31.6: values escaped, no web references, one file with inline CSS and script
x="$(copy)"; printf -- '- 2026-12-11 · <script>alert(1)</script>\n' >> "$x/inbox.md"; run "$x" >/dev/null
check "T5 escaped" "$(has "$x/board.html" '&lt;script&gt;alert(1)&lt;/script&gt;')" "1"
check "T5 raw tag absent" "$(has "$x/board.html" '<script>alert(1)')" "0"
check "T5 no http(s) reference" "$(grep -c 'https\?://' "$x/board.html")" "0"
check "T5 no linked files" "$(grep -cE '<link|src=' "$x/board.html")" "0"
check "T5 inline style" "$(grep -c '<style>' "$x/board.html")" "1"

# T6 -> AC-31.7: glue_status.py output unchanged
bash "$root/scripts/test_glue-status.sh" >/dev/null 2>&1; rc=$?
check "T6 test_glue-status.sh passes" "$rc" "0"

# T7 -> AC-31.8: the skills run the script under board: none only
atg="$root/core/skills/add-to-glue/SKILL.md"; ow="$root/core/skills/owl/SKILL.md"; me="$root/core/skills/me/SKILL.md"
step3="$(awk '/^3\. \*\*`board: none`/{on=1} /^4\. /{on=0} on' "$atg")"
check "T7 add-to-glue names glue_board.py in step 3" "$(printf '%s\n' "$step3" | grep -c 'glue_board.py')" "1"
check "T7 add-to-glue names it nowhere else" "$(grep -c 'glue_board.py' "$atg")" "1"
check "T7 owl names glue_board.py under board: none" "$(grep 'glue_board.py' "$ow" | grep -c 'board: none')" "1"
check "T7 owl names it nowhere else" "$(grep -c 'glue_board.py' "$ow")" "1"
check "T7 me copies glue_board.py with glue_status.py" "$(grep -F 'S="$D/glue_status.py"' "$me" | grep -c 'glue_board.py')" "1"

# ---- Spec 033 ----
fx33="$root/tests/fixtures/glue-board-033"
copy33(){ local t; t="$(mktemp -d)/g"; cp -r "$fx33" "$t"; mkdir -p "$t/owl"; echo "$t"; }
today="$(python3 -c 'from datetime import datetime
try:
    from zoneinfo import ZoneInfo; print(datetime.now(ZoneInfo("Europe/London")).date())
except Exception:
    from datetime import date; print(date.today())')"
yday="$(python3 -c "from datetime import date, timedelta; print(date.fromisoformat('$today') - timedelta(days=1))")"

# T1 -> AC-33.1, AC-33.3: to-dos, ideas and Glue log
t="$(copy33)"; run "$t" >/dev/null; tb="$t/board.html"
check "33 T1 to-do count" "$(has "$tb" 'To do · 3')" "1"
check "33 T1 ideas count" "$(has "$tb" 'Ideas · 2')" "1"
check "33 T1 log count" "$(has "$tb" 'Glue log · 4')" "1"
check "33 T1 to-do rows" "$(grep -c 'class="row todo"' "$tb")" "3"
check "33 T1 glue: to-do goes to the log" "$(grep 'tidy board CSS' "$tb" | grep -c 'class="row log"')" "1"
check "33 T1 ideas and log start collapsed" "$(grep -c '<details class="fold">' "$tb")" "2"
check "33 T1 ticked line absent" "$(has "$tb" 'Ticked to-do')" "0"

# T2 -> AC-33.2: epics by best priority, then name; No epic last; pill and date
check "33 T2 epic order" "$(grep -o '<h3 class="epic">[^<]*' "$tb" | sed 's/.*>//' | tr '\n' ',')" "Redline,Career framework,No epic,"
check "33 T2 priority pill" "$(has "$tb" '<span class="prio p2">P2</span>')" "1"
check "33 T2 to-do date" "$(grep 'Book dentist' "$tb" | grep -c '<span class="date">12 Dec</span>')" "1"
check "33 T2 epic segment not in the text" "$(grep 'Reply to Ryan' "$tb" | grep -c 'epic:')" "0"

# T3 -> AC-33.4, AC-33.5: Today strip from owl/today.json and today's focus records
cat > "$t/owl/today.json" <<JSON
{"date": "$today", "writtenAt": "${today}T08:00:00+00:00",
 "meetings": [{"start": "10:00", "end": "10:30", "subject": "Standup"}],
 "free": [{"start": "13:00", "end": "15:00"}],
 "plan": [{"text": "Build spec 033", "skill": "build-from-spec", "done": true},
          {"text": "Review MRs", "skill": null, "done": false},
          {"text": "Write retro", "skill": "retro", "done": false},
          {"text": "Fourth item hidden", "skill": null, "done": false}]}
JSON
printf '{"date":"%s","focus":"Later focus","budget":30,"startedAt":"%sT10:30:00+00:00","status":"active"}\n' "$today" "$today" > "$t/owl/focus-$today-1.json"
printf '{"date":"%s","focus":"Earlier focus","budget":45,"startedAt":"%sT09:00:00+00:00","checkedAt":"%sT09:40:00+00:00","status":"done","outcome":"ok"}\n' "$today" "$today" "$today" > "$t/owl/focus-$today-2.json"
run "$t" >/dev/null
check "33 T3 meeting" "$(has "$tb" '10:00–10:30 Standup')" "1"
check "33 T3 free gap" "$(has "$tb" '13:00–15:00 free')" "1"
check "33 T3 ticked plan item" "$(grep -c '<li class="plan done">.*Build spec 033' "$tb")" "1"
check "33 T3 at most 3 plan items" "$(grep -c '<li class="plan' "$tb")" "3"
check "33 T3 focus in start order" "$(grep -o '<span class="ftext">[^<]*' "$tb" | sed 's/.*>//' | tr '\n' ',')" "Earlier focus,Later focus,"
check "33 T3 used of budget" "$(has "$tb" '40 of 45 min')" "1"
y="$(copy33)"; sed "s/\"date\": \"$today\"/\"date\": \"$yday\"/" "$t/owl/today.json" > "$y/owl/today.json"; run "$y" >/dev/null
check "33 T3 yesterday's plan: none for today" "$(has "$y/board.html" 'No plan for today')" "1"
check "33 T3 no focus today" "$(has "$y/board.html" 'No focus yet today')" "1"

# T4 -> AC-33.8: escaped epic, page rules from AC-31.6, glue_status.py unchanged
z="$(copy33)"; printf -- '- 2026-12-14 · (todo) Escape me · epic: <script>x()</script>\n' >> "$z/inbox.md"; run "$z" >/dev/null
check "33 T4 epic escaped" "$(has "$z/board.html" '&lt;script&gt;x()&lt;/script&gt;')" "1"
check "33 T4 raw tag absent" "$(has "$z/board.html" '<script>x()')" "0"
check "33 T4 no http(s) reference" "$(grep -c 'https\?://' "$z/board.html")" "0"
check "33 T4 no linked files" "$(grep -cE '<link|src=' "$z/board.html")" "0"
bash "$root/scripts/test_glue-status.sh" >/dev/null 2>&1; rc=$?
check "33 T4 test_glue-status.sh passes" "$rc" "0"

# T5 -> AC-33.6, AC-33.7: Owl writes today.json and edits lines only when asked
check "33 T5 owl names owl/today.json" "$(grep -c 'owl/today.json' "$ow" | awk '{print ($1>0)?"yes":"no"}')" "yes"
check "33 T5 today.json fields" "$(grep -cF '{date, writtenAt, meetings: [{start, end, subject}], free: [{start, end}], plan: [{text, skill, done}]}' "$ow")" "1"
check "33 T5 no attendees or bodies" "$(grep -c 'no attendees or bodies' "$ow")" "1"
check "33 T5 priority and epic rule" "$(grep -c '^## Priority, epic and done' "$ow")" "1"
check "33 T5 done edit" "$(grep -cF 'turns `- ` into `- [x] ` and adds ` Done YYYY-MM-DD`' "$ow")" "1"
check "33 T5 old never-edit rule gone" "$(grep -ci 'never ticks or edits inbox lines' "$ow")" "0"

# T6 -> AC-33.9: filters in headless Chrome
f="$(copy33)"; run "$f" >/dev/null
facts="$(node "$root/scripts/board_filters_check.mjs" "$f/board.html" 2>&1)"
fact(){ printf '%s\n' "$facts" | sed -n "s/^$1=//p"; }
check "33 T6 browser ran" "$(fact error)" ""
check "33 T6 opening the page saves nothing" "$(fact saved_on_load)" "null"
check "33 T6 all ticked at first" "$(fact all_ticked)" "true"
check "33 T6 one box per category" "$(fact boxes)" "4"
check "33 T6 unticking build hides build lines" "$(fact build_hidden)" "true"
check "33 T6 log header shows visible only" "$(fact log_header)" "Glue log · 1"
check "33 T6 None then idea shows only ideas" "$(fact visible_after_idea)" "idea,idea"
check "33 T6 ideas header" "$(fact ideas_header)" "Ideas · 2"
check "33 T6 choice kept after reload" "$(fact kept_after_reload)" "idea"
check "33 T6 lines kept after reload" "$(fact visible_after_reload)" "idea,idea"

if [ "$fails" -eq 0 ]; then echo "all passed"; else echo "$fails failed"; exit 1; fi
