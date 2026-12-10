#!/usr/bin/env bash
# Tests for check-frontmatter.py and the pre-commit hook. Run: bash scripts/test_check-frontmatter.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
t="$(mktemp -d)"
mkdir -p "$t/core/skills/demo"
skill="$t/core/skills/demo/SKILL.md"
run(){ (cd "$t" && python3 "$here/check-frontmatter.py" core); }
write(){ printf -- '---\nname: %s\ndescription: %s\n---\n\n# Demo\n' "$1" "$2" > "$skill"; }

write demo '"Does a thing: well."'
out="$(run)"; rc=$?
check "clean skill passes" "$rc:$out" "0:check-frontmatter: ok"

# 317e261: unquoted ': '
write demo 'Does a thing: well.'
out="$(run)"; rc=$?
check "unquoted ': ' fails" "$rc" "1"
check "unquoted ': ' message" "$out" "core/skills/demo/SKILL.md:3: description: unquoted value contains ': ' (wrap it in double quotes)"

# f828d70: angle brackets
write demo '"Use on add <name>."'
out="$(run)"; rc=$?
check "angle brackets fail" "$rc" "1"
check "angle brackets message" "$out" "core/skills/demo/SKILL.md:3: description contains '<' or '>' (claude.ai rejects them; use [name])"

write other '"Fine."'
out="$(run)"; rc=$?
check "name must match folder" "$rc:$out" "1:core/skills/demo/SKILL.md:2: name 'other' does not match folder 'demo'"

write demo '"Unclosed'
out="$(run)"; rc=$?
check "unclosed quote fails" "$rc" "1"

printf -- '---\nname: demo\n---\n' > "$skill"
out="$(run)"; rc=$?
check "missing description fails" "$rc:$out" "1:core/skills/demo/SKILL.md:1: missing 'description'"

printf -- '# no frontmatter\n' > "$skill"
out="$(run)"; rc=$?
check "missing frontmatter fails" "$rc" "1"

long="$(python3 -c 'print("a"*1100)')"
write demo "\"$long\""
out="$(run)"; rc=$?
check "over 1024 characters fails" "$rc:$out" "1:core/skills/demo/SKILL.md:3: description is 1100 characters (max 1024)"

write demo '"Fine."'
mkdir -p "$t/core/.claude-plugin"
printf '{"name": "x",}' > "$t/core/.claude-plugin/plugin.json"
out="$(run)"; rc=$?
check "invalid plugin JSON fails" "$rc" "1"
rm "$t/core/.claude-plugin/plugin.json"

out="$(cd "$t" && python3 "$here/check-frontmatter.py" nope)"; rc=$?
check "missing path exits 2" "$rc:$out" "2:check-frontmatter: no such path: nope"

# Hook: blocks a bad commit, allows a good one
repo="$(mktemp -d)"
(cd "$repo" && git init -q && git config user.email t@example.com && git config user.name t \
  && mkdir -p scripts .githooks core/skills/demo \
  && cp "$here/check-frontmatter.py" "$here/check-names.sh" "$here/check-shared.py" scripts/ \
  && cp "$here/../.githooks/pre-commit" .githooks/ && git config core.hooksPath .githooks)
printf -- '---\nname: demo\ndescription: Bad: value\n---\n' > "$repo/core/skills/demo/SKILL.md"
out="$(cd "$repo" && git add -A && git commit -qm bad 2>&1)"; rc=$?
check "hook blocks a broken skill" "$rc" "1"
problem="core/skills/demo/SKILL.md:3: description: unquoted value contains ': ' (wrap it in double quotes)"
check "AC-26.3 bad commit prints its problem line once" "$(printf '%s\n' "$out" | grep -cxF "$problem")" "1"
check "AC-26.3 bad commit ends with the pre-commit line" "$(printf '%s\n' "$out" | tail -n 1)" "pre-commit: fix the lines above, then commit again."
printf -- '---\nname: demo\ndescription: "Good: value"\n---\n' > "$repo/core/skills/demo/SKILL.md"
out="$(cd "$repo" && git add -A && git commit -qm good 2>&1)"; rc=$?
check "hook allows a fixed skill" "$rc" "0"
check "AC-26.3 good commit prints no check- line" "$(printf '%s\n' "$out" | grep -c '^check-')" "0"

rm -rf "$t" "$repo"
[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
