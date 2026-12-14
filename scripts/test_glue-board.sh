#!/usr/bin/env bash
# Tests for spec 031 (board page on the laptop). Run: bash scripts/test_glue-board.sh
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
check "T1 line 2 is the version line" "$(sed -n 2p "$s" 2>/dev/null)" "# glue-scripts-version: 0.4.0"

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

# T4 -> AC-31.5: 20 open and ticked lines: 15 newest first, overflow line, no ticked line, dates
check "T4 header" "$(has "$b" 'To do · 20 open')" "1"
check "T4 overflow" "$(has "$b" 'and 5 more in inbox.md')" "1"
check "T4 rows shown" "$(grep -c 'class="todo"' "$b")" "15"
check "T4 newest first" "$(grep -o 'open item [0-9]*' "$b" | head -3 | tr '\n' ',')" "open item 20,open item 19,open item 17,"
check "T4 oldest shown is 06" "$(grep -o 'open item [0-9]*' "$b" | tail -1)" "open item 06"
check "T4 older lines left out" "$(has "$b" 'open item 05')" "0"
check "T4 no ticked line" "$(has "$b" 'done item')" "0"
check "T4 date on the right" "$(has "$b" '<span class="date">10 Dec</span>')" "11"
check "T4 date shown once, not in the text" "$(has "$b" '2026-12-10 ·')" "0"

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

if [ "$fails" -eq 0 ]; then echo "all passed"; else echo "$fails failed"; exit 1; fi
