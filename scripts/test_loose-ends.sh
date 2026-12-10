#!/usr/bin/env bash
# Tests for spec 026 (AC-26.2, AC-26.4 to AC-26.7). Run: bash scripts/test_loose-ends.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
has(){ grep -qF -- "$3" "$2" && check "$1" yes yes || check "$1: $3" no yes; }
gone(){ grep -qE -- "$3" "$2" && check "$1: $3" present gone || check "$1" gone gone; }
mv=core/skills/make-verify/SKILL.md
wr=core/skills/writing/SKILL.md

# AC-26.2 make-verify uses port-owner.sh
has "AC-26.2 scripts list names port-owner.sh" $mv '`save-exchange.sh` (bash and `curl`), and `port-owner.sh` (bash, with `lsof` or `ss`)'
has "AC-26.2 step 6 copies port-owner.sh for every surface" $mv 'Copy this skill'"'"'s own `scripts/redact-evidence.py` and `scripts/port-owner.sh` into the new skill'"'"'s `scripts/` (both executable, for every surface)'
has "AC-26.2 Helpers lists port-owner.sh for every surface" $mv 'Every skill lists `scripts/port-owner.sh` with its invocation'
has "AC-26.2 step 8 confirms the Doctor call" $mv 'Before the checker, confirm the Doctor calls `scripts/port-owner.sh`; if it doesn'"'"'t, add the call.'
check "AC-26.2 step 8 line comes before the checker line" \
  "$(awk '/Before the checker, confirm the Doctor/{a=NR} /then run `python3 \[this skill/{b=NR} END{print (a && b && a<b) ? "yes" : "no"}' $mv)" "yes"

# AC-26.5 five dry-run gaps
has "AC-26.5.1 try-start" $mv '- Try-start: run step 4'"'"'s run command once from the repo root with `nohup` in the background, output to `.verify-scratch/try-start.log` and its pid to `.verify-scratch/pid`. Wait up to 60 seconds for the ready signal (the page heading or a health route answers), then stop that pid and read the log for the cases below.'
check "AC-26.5.1 try-start is step 5's first bullet" "$(awk '/^## 5\./{f=1;next} f&&/^- /{print substr($0,1,12); exit}' $mv)" "- Try-start:"
has "AC-26.5.2 no database" $mv 'a free port each run and, only if the app uses a database, its own database name'
has "AC-26.5.3 sign-in" $mv 'one check that changes no app data (signing in or getting a token may create a session; nothing else is written): process up, `.claude/skills/verify-[app]/scripts/port-owner.sh [port] .verify-scratch/pid` exits 0 (exit 1 fails the Doctor),'
has "AC-26.5.4 branch first" $mv 'First create branch `chore/verify-[app]` (or `chore/verify-[app]-refresh`) from the current branch, or switch to it if a declined run left it, so nothing is written on the starting branch.'
check "AC-26.5.4 step 6 starts with the branch line" "$(awk '/^## 6\./{getline; print substr($0,1,26); exit}' $mv)" "First create branch \`chore"
has "AC-26.5.4 step 9 stays on the branch" $mv '- Stay on the branch from step 6.'
has "AC-26.5.5 fresh shell" $mv 'Each shell call is fresh: only files on disk carry over, not variables, `cd`, functions or exports. Every block starts at the repo root and reads what it needs from files (the pid from `.verify-scratch/pid`, the port from `.verify-evidence/port`, both written by Launch). A process outlives its shell only when started with `nohup` and its pid saved.'
gone "AC-26.5 old Doctor text gone" $mv 'one read-only check'
gone "AC-26.5 old database text gone" $mv 'own database name each run\.'
gone "AC-26.5 old shell text gone" $mv 'Each shell is fresh, so every Drive block'
gone "AC-26.5 old step 9 branch line gone" $mv '^- Create branch'

# AC-26.4 README
has "AC-26.4 make-verify bullet" README.md '- `make-verify` writes a repo'"'"'s own verify skill for a web UI app, an HTTP service or API, or both (laptop path).'
has "AC-26.4 test list adds save-exchange" README.md '`test_save-exchange.sh`'
has "AC-26.4 test list adds port-owner" README.md '`test_port-owner.sh`'
gone "AC-26.4 old README wording gone" README.md 'for a web UI app \(laptop path\)'

# AC-26.6 writing
has "AC-26.6 writing loads for every draft" $wr 'Load this skill for every draft people will read, wherever it is written: chat, a file, Claude Docs, Notion, Google Docs, Confluence, Slack or email. Text written straight into a docs tool is still a draft.'
check "AC-26.6 rule is in section 0" "$(awk '/^## 0\. /{f=1;next} /^## /{f=0} f' $wr | grep -cF 'Load this skill for every draft')" "1"
check "AC-26.6 description ending" \
  "$(sed -n 's/^description: "\(.*\)"$/\1/p' $wr | grep -c 'Use for drafting, editing or reviewing prose, including text written straight into Notion, Claude Docs or another docs tool\.$')" "1"

# AC-26.7 CHANGELOG, plugin.json, repo checks
check "AC-26.7 last heading is Unreleased" "$(grep '^## ' CHANGELOG.md | tail -n 1)" "## Unreleased"
check "AC-26.7 one Unreleased heading" "$(grep -c '^## Unreleased$' CHANGELOG.md)" "1"
has "AC-26.7 changelog line" CHANGELOG.md '- Spec 026: make-verify Doctors check the port owner with the new port-owner.sh, five step-wording gaps closed, pre-commit is quiet on success, writing loads for every draft (Notion included)'
check "AC-26.7 plugin.json unchanged" "$(git diff --exit-code origin/main -- core/.claude-plugin/plugin.json >/dev/null 2>&1; echo $?)" "0"
python3 scripts/check-frontmatter.py >/dev/null 2>&1; check "AC-26.7 check-frontmatter passes" "$?" "0"
bash scripts/check-names.sh >/dev/null 2>&1; check "AC-26.7 check-names passes" "$?" "0"
python3 scripts/check-shared.py >/dev/null 2>&1; check "AC-26.7 check-shared passes" "$?" "0"

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
