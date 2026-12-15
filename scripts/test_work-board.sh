#!/usr/bin/env bash
# Tests for the work board page (profiles/work/board/index.html), live as the Glue · Work artifact.
# Run: bash scripts/test_work-board.sh   (needs Google Chrome; CHROME_BIN overrides its path)
set -u
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/.." && pwd)"
page="$root/profiles/work/board/index.html"
fx="$root/tests/fixtures/work-board"
prof="$root/profiles/work/skills/profile-work/SKILL.md"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }

# T1: the work profile points at the board artifact
check "T1 board slug" "$(grep -c '^board: 3d712498-0bf9-4bc9-b5fe-ada5baaa1a99$' "$prof")" "1"
check "T1 board url" "$(grep -c '^board.url: https://claude.ai/artifact/8b44KrKXiaSCBX2jAqhzpG$' "$prof")" "1"
check "T1 no board: none" "$(grep -c '^board: none' "$prof")" "0"
check "T1 folder kept for telemetry" "$(grep -c '^folder: ~/glue/$' "$prof")" "1"

# T2: the page is one self-contained file that only uses the db capability
check "T2 one script block" "$(grep -c '<script>' "$page")" "1"
check "T2 asks only for db" "$(grep -o "claude.use('[a-z]*')" "$page" | sort -u | tr '\n' ' ')" "claude.use('db') "

# T3: in headless Chrome with the stand-in database
facts="$(node "$here/work_board_check.mjs" "$page" "$fx" 2>&1)"
fact(){ printf '%s\n' "$facts" | sed -n "s/^$1=//p"; }
check "T3 browser ran" "$(fact error)" ""
check "T3 loaded" "$(fact loaded)" "true"
check "T3 no page errors" "$(fact page_errors)" "0"
check "T3 never shows 'undefined'" "$(fact undefined_shown)" "false"
check "T3 item in the board schema (desc, no num) reads" "$(fact board_schema_row)" "|PR merged: glue-033|Written by add-to-glue with the board schema"
check "T3 no created dates in rows" "$(fact created_dates_in_rows)" "0"
check "T3 late due date marked" "$(fact due_late)" "Due 10 Dec"
check "T3 focus actions on one row" "$(fact focus_buttons)" "Pause+Lunch+Extend +15 min+Next focus"
check "T3 Next focus is the main action" "$(fact next_is_main)" "true"
check "T3 current focus row" "$(fact now_row)" "Career framework: catch-up prep"
check "T3 phone: meta under the title" "$(fact phone_meta_below_title)" "true"
check "T3 phone: titles keep their width" "$(fact phone_titles_wide)" "true"
check "T3 phone: no sideways scroll" "$(fact phone_no_sideways)" "true"
check "T3 Next focus writes" "$(fact next_writes)" "update owl/focus-2026-12-15-2,update owl/today,update tickets/t-5,set owl/focus-2026-12-15-3"
check "T3 Next focus marks the linked item done" "$(fact linked_item_done)" "done"
check "T3 Next focus starts the next slot" "$(fact new_focus)" "#2 Interview remote engineers on AI usage|t-2"

if [ "$fails" -eq 0 ]; then echo "all passed"; else echo "$fails failed"; exit 1; fi
