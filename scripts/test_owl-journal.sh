#!/usr/bin/env bash
# Tests for spec 027 (Owl journal lines and inbox to-dos). Run: bash scripts/test_owl-journal.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
p="$root/core/skills/owl/scripts/inbox_todos.py"
owl="$root/core/skills/owl/SKILL.md"
jr="$root/core/skills/journal/SKILL.md"
ref="$root/core/skills/owl/references/inbox-todos.md"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
has(){ if grep -qF -- "$3" "$2"; then echo "ok   - $1"; else echo "FAIL - $1 (missing [$3] in ${2#$root/})"; fails=$((fails+1)); fi; }
run(){ python3 "$p" "$@" 2>&1; echo "rc=$?"; }
T=$'\t'
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

# Fixture: one line of each kind, a future date, ties and an untagged to-do.
cat > "$tmp/inbox.md" <<'EOF'
# Inbox

- 2026-12-05 · P2 · Write the retro notes
- 2026-12-01 · untagged old to-do (from journal)
- 2026-12-03 · P1 · Fix the calendar merge
- [x] 2026-11-20 · P1 · Ticked one
- 2026-12-02 · Idea: a dark mode
- 2026-12-02 · Stage finished: shape for X
- 2026-12-02 · PR opened: #12
- 2026-12-02 · PR merged: #12
- 2026-12-02 · Deploy succeeded: web
- 2026-12-02 · Note: Noticed during 026: 2 items
- 2026-12-02 · Ask Sam about the logo (handoff)
- 2027-03-08 · P1 · Clocks change: check the cron
- 2026-12-03 · P1 · Second P1 same date
* 2026-12-01 · P1 · Not a list dash
- 2026-12-01 · P3 · Tidy the glossary
- 2026-12-04 · P2 · Older-date P2 wins? no, newer
- 2026-12-02 · P2 · Older P2
- 2026-12-10 · today's untagged to-do
EOF

# AC-27.4 selection, AC-27.5 order (P1, P2, P3, none; oldest date; file order)
check "AC-27.4/5 selection and order, limit 20" "$(run "$tmp/inbox.md" --today 2026-12-10 --limit 20)" \
"P1${T}2026-12-03${T}-${T}Fix the calendar merge
P1${T}2026-12-03${T}-${T}Second P1 same date
P2${T}2026-12-02${T}-${T}Older P2
P2${T}2026-12-04${T}-${T}Older-date P2 wins? no, newer
P2${T}2026-12-05${T}-${T}Write the retro notes
P3${T}2026-12-01${T}-${T}Tidy the glossary
-${T}2026-12-01${T}-${T}untagged old to-do (from journal)
-${T}2026-12-10${T}-${T}today's untagged to-do
rc=0"
check "AC-27.4 future-dated line shows once due" "$(python3 "$p" "$tmp/inbox.md" --today 2027-03-08 --limit 20 | grep -c 'Clocks change')" "1"
check "AC-27.4 today's to-do kept, later dropped" "$(run "$tmp/inbox.md" --today 2026-12-01 --limit 20)" \
"P3${T}2026-12-01${T}-${T}Tidy the glossary
-${T}2026-12-01${T}-${T}untagged old to-do (from journal)
rc=0"
# AC-27.5 default limit 3, empty, to-do-free, missing
check "AC-27.5 default limit 3" "$(run "$tmp/inbox.md" --today 2026-12-10)" \
"P1${T}2026-12-03${T}-${T}Fix the calendar merge
P1${T}2026-12-03${T}-${T}Second P1 same date
P2${T}2026-12-02${T}-${T}Older P2
rc=0"
: > "$tmp/empty.md"
check "AC-27.5 empty inbox" "$(run "$tmp/empty.md" --today 2026-12-10)" "rc=0"
printf '# Inbox\n\n- 2026-12-02 · Idea: x\n- [x] 2026-12-01 · done\n' > "$tmp/none.md"
check "AC-27.5 to-do-free inbox" "$(run "$tmp/none.md" --today 2026-12-10)" "rc=0"
check "AC-27.5 missing file" "$(python3 "$p" "$tmp/nope.md" 2>&1 >/dev/null; echo "rc=$?")" "No inbox.md at $tmp/nope.md
rc=1"
check "AC-27.5 missing file prints nothing on stdout" "$(python3 "$p" "$tmp/nope.md" 2>/dev/null)" ""

# AC-27.6 slots
check "AC-27.6 slots from free gaps" "$(run "$tmp/inbox.md" --today 2026-12-10 --free "10:00-10:45,13:00-14:00")" \
"P1${T}2026-12-03${T}10:00-10:30${T}Fix the calendar merge
P1${T}2026-12-03${T}13:00-13:30${T}Second P1 same date
P2${T}2026-12-02${T}13:30-14:00${T}Older P2
rc=0"
check "AC-27.6 gaps under 30 min skipped, then no slot" "$(run "$tmp/inbox.md" --today 2026-12-10 --free "09:00-09:20,11:00-11:30")" \
"P1${T}2026-12-03${T}11:00-11:30${T}Fix the calendar merge
P1${T}2026-12-03${T}no slot${T}Second P1 same date
P2${T}2026-12-02${T}no slot${T}Older P2
rc=0"
check "AC-27.6 earliest first when gaps are out of order" "$(run "$tmp/inbox.md" --today 2026-12-10 --limit 1 --free "15:00-16:00,09:00-09:30")" \
"P1${T}2026-12-03${T}09:00-09:30${T}Fix the calendar merge
rc=0"
# Extra (review): the spec's "no overlap" decision, and the 📅 Free line's en dash.
check "AC-27.6 overlapping gaps give no overlapping slots" "$(run "$tmp/inbox.md" --today 2026-12-10 --free "10:15-11:00,10:00-10:30")" \
"P1${T}2026-12-03${T}10:00-10:30${T}Fix the calendar merge
P1${T}2026-12-03${T}10:30-11:00${T}Second P1 same date
P2${T}2026-12-02${T}no slot${T}Older P2
rc=0"
check "AC-27.6 en dash accepted" "$(run "$tmp/inbox.md" --today 2026-12-10 --limit 1 --free "09:00–10:00")" \
"P1${T}2026-12-03${T}09:00-09:30${T}Fix the calendar merge
rc=0"
check "AC-27.6 --free \"\" means none" "$(run "$tmp/inbox.md" --today 2026-12-10 --limit 1 --free "")" \
"P1${T}2026-12-03${T}no slot${T}Fix the calendar merge
rc=0"

# AC-27.1 journal skill
has "AC-27.1 focus tag listed" "$jr" '- `focus`: a focus set, done, parked or switched, written by Owl'
has "AC-27.1 wrap pulls focus only without a focus line" "$jr" 'only when today'"'"'s file has no `· focus ·` line naming that focus'

# AC-27.2 owl journal lines
has "AC-27.2 set shape" "$owl" '`- HH:MM · focus · set: <focus> (<budget> min)`'
has "AC-27.2 close shape" "$owl" '`- HH:MM · focus · <done|parked|switched>: <focus> · <outcome> (<used> of <budget> min)`'
has "AC-27.2 switch order" "$owl" 'A switch writes the `switched` line, then the new `set` line.'
has "AC-27.2 times" "$owl" 'HH:MM comes from `startedAt` (set) or `checkedAt` (close)'
has "AC-27.2 journal step 1 append" "$owl" "with the journal skill's step 1 append (or its Notes rule under \`notes: notion\`)"
# AC-27.3
has "AC-27.3 exact-line dedupe" "$owl" 'grep -qxF'
has "AC-27.3 no line for other events" "$owl" 'Owl writes no journal line for time checks, hand-offs, sweeps, a "wrap up" choice or a new budget.'
has "AC-27.3 folder not reachable" "$owl" 'When the Glue folder can'"'"'t be reached, Owl writes no journal line and adds no message beyond `Glue folder not reachable`.'
# AC-27.7
has "AC-27.7 to-dos heading" "$owl" '`📝 To-dos`'
has "AC-27.7 to-do line shape" "$owl" '`<n>. <text, up to 70 characters> · <priority> · 🕒 <slot>`'
has "AC-27.7 none" "$owl" '`📝 No open to-dos`'
has "AC-27.7 gate" "$owl" 'under `board: none` without `notes: notion`, and only when there is no `owl/focus-<today>-*` record yet'
has "AC-27.7 no calendar" "$owl" 'leave out `· 🕒 <slot>`'
has "AC-27.7 claude app reference" "$owl" 'references/inbox-todos.md'
has "AC-27.7 script call" "$owl" 'scripts/inbox_todos.py'
if [ -f "$ref" ]; then echo "ok   - AC-27.7 reference file exists"; else echo "FAIL - AC-27.7 reference file missing"; fails=$((fails+1)); fi
# AC-27.8
has "AC-27.8 one multi-select question" "$owl" 'ask one multi-select question: book which slots'
has "AC-27.8 subject" "$owl" '`🦉 To-do: <text, up to 60 characters>`'
has "AC-27.8 no yes, no booking" "$owl" '"None", no answer or an unattended run books nothing'
has "AC-27.8 third kind of event" "$owl" 'Owl may offer three kinds'

# AC-27.9 changelog, untouched files, frontmatter
base="$(git -C "$root" merge-base origin/main HEAD 2>/dev/null)"
if [ -n "$base" ]; then
  changed="$(git -C "$root" diff --name-only "$base" HEAD; git -C "$root" diff --name-only HEAD)"
  check "AC-27.9 plugin.json untouched" "$(printf '%s\n' "$changed" | grep -c '^core/\.claude-plugin/plugin\.json$')" "0"
  check "AC-27.9 core/hooks untouched" "$(printf '%s\n' "$changed" | grep -c '^core/hooks/')" "0"
else
  echo "FAIL - AC-27.9 no origin/main to diff against"; fails=$((fails+1))
fi
check "AC-27.9 one changelog line under Unreleased" \
  "$(awk '/^## /{u=($0=="## Unreleased")} u&&/spec 027/' "$root/CHANGELOG.md" | wc -l | tr -d ' ')" "1"
check "AC-27.9 check-frontmatter passes" "$(cd "$root" && python3 scripts/check-frontmatter.py; echo "rc=$?")" "check-frontmatter: ok
rc=0"

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
