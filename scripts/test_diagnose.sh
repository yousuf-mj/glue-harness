#!/usr/bin/env bash
# Tests for spec 029 (diagnose skill). Run: bash scripts/test_diagnose.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
skill="$root/core/skills/diagnose/SKILL.md"
rc="$root/core/skills/review-code/SKILL.md"
fails=0
ok(){ echo "ok   - $1"; }
bad(){ echo "FAIL - $1"; fails=$((fails+1)); }
has(){ if [ -f "$skill" ] && grep -qF -- "$2" "$skill"; then ok "$1"; else bad "$1 (missing [$2])"; fi; }

# AC-29.1: name and description.
has "AC-29.1 name" 'name: "diagnose"'
desc="$(grep -m1 '^description:' "$skill" 2>/dev/null)"
for p in "diagnose" "debug this" "cause isn't known"; do
  if printf '%s' "$desc" | grep -qF -- "$p"; then ok "AC-29.1 description names [$p]"; else bad "AC-29.1 description names [$p]"; fi
done

# AC-29.2: the rule before step 3, the step 1 done-list, redaction.
has "AC-29.2 rule" "No red command, no hypothesis."
rule_line="$(grep -nF "No red command, no hypothesis." "$skill" 2>/dev/null | head -1 | cut -d: -f1)"
step3_line="$(grep -n '^## 3\. ' "$skill" 2>/dev/null | head -1 | cut -d: -f1)"
if [ -n "$rule_line" ] && [ -n "$step3_line" ] && [ "$rule_line" -lt "$step3_line" ]; then ok "AC-29.2 rule comes before step 3"; else bad "AC-29.2 rule comes before step 3"; fi
# Six steps, in order.
heads="$(grep -E '^## [1-6]\. ' "$skill" 2>/dev/null | sed -E 's/^## ([1-6])\. .*/\1/' | tr -d '\n')"
if [ "$heads" = "123456" ]; then ok "AC-29.2 six steps in order"; else bad "AC-29.2 six steps in order (got [$heads])"; fi
has "AC-29.2 done: run once, output shown" "run at least once"
has "AC-29.2 done: red-capable" "red-capable"
has "AC-29.2 done: same verdict" "same verdict every run"
has "AC-29.2 done: seconds" "takes seconds"
has "AC-29.2 done: unattended" "runs unattended"
has "AC-29.2 redaction" "<REDACTED>"

# AC-29.3: hypotheses and the fresh second opinion.
has "AC-29.3 3 to 5 ranked" "3 to 5 ranked"
has "AC-29.3 hypothesis form" "If <X> is the cause"
has "AC-29.3 fresh second opinion" "fresh second opinion"
has "AC-29.3 reviewer prompt from bug mode" "Diagnose the root cause. Say what evidence would confirm it."

# AC-29.4: one change at a time, debug tag, cleanup grep, rerun to green.
has "AC-29.4 one thing at a time" "one thing at a time"
has "AC-29.4 debug tag" "[DEBUG-"
has "AC-29.4 step 6 greps the tag" 'grep -rnF --exclude-dir=.git "[DEBUG-<4 hex>]" .'
# Review fix: clean-up (step 6) comes before the open-pr hand-off.
c6="$(grep -n '^## 6\. ' "$skill" 2>/dev/null | cut -d: -f1)"; hand="$(grep -nF 'hand it to `open-pr`' "$skill" 2>/dev/null | cut -d: -f1)"
if [ -n "$c6" ] && [ -n "$hand" ] && [ "$c6" -lt "$hand" ]; then ok "AC-29.5 clean-up before the open-pr hand-off"; else bad "AC-29.5 clean-up before the open-pr hand-off"; fi
has "AC-29.4 step 5 reruns the step 1 command" "rerun the step 1 command"

# AC-29.5: stop, hand-offs, Glue, length.
has "AC-29.5 no red command stop" "No red command: <what was tried>"
has "AC-29.5 hands to open-pr" "\`open-pr\`"
has "AC-29.5 names quick-spec" "\`quick-spec\`"
has "AC-29.5 runs add-to-glue" "\`add-to-glue\`"
has "AC-29.5 credits Pocock" "Source:"
has "AC-29.5 credits diagnosing-bugs" "diagnosing-bugs"
has "AC-29.5 credits MIT licence" "MIT licence"
lines="$([ -f "$skill" ] && wc -l < "$skill" | tr -d ' ')"
if [ -n "$lines" ] && [ "$lines" -le 110 ]; then ok "AC-29.5 at most 110 lines ($lines)"; else bad "AC-29.5 at most 110 lines (${lines:-missing})"; fi

# AC-29.6: review-code has no bug mode, and the new description.
if grep -n -i "bug" "$rc" >/dev/null; then bad "AC-29.6 no 'bug' in review-code"; else ok "AC-29.6 no 'bug' in review-code"; fi
want='description: "Review a code diff against its spec with fresh-context reviewers that never saw the conversation, then triage with the user."'
if grep -qxF -- "$want" "$rc"; then ok "AC-29.6 review-code description"; else bad "AC-29.6 review-code description"; fi

# AC-29.7: protected paths unchanged against main.
base="$(git -C "$root" merge-base origin/main HEAD 2>/dev/null)"
if [ -z "$base" ]; then bad "AC-29.7 no origin/main to diff against"
else
  hits="$(git -C "$root" diff --name-only "$base" -- core/skills/build-from-spec core/skills/orchestrate-build core/.claude-plugin; git -C "$root" diff --name-only origin/main...HEAD -- core/skills/build-from-spec core/skills/orchestrate-build core/.claude-plugin)"
  if [ -z "$hits" ]; then ok "AC-29.7 protected paths unchanged"; else bad "AC-29.7 protected paths changed: $hits"; fi
fi

# AC-29.8: CHANGELOG ends with ## Unreleased holding the spec 029 line; docs rows.
cl="$root/CHANGELOG.md"
last_h="$(grep -n '^## ' "$cl" | tail -1)"
if printf '%s' "$last_h" | grep -qF "## Unreleased"; then ok "AC-29.8 CHANGELOG ends with ## Unreleased"; else bad "AC-29.8 CHANGELOG ends with ## Unreleased"; fi
if sed -n "/^## Unreleased/,\$p" "$cl" | grep -qF -- "- Spec 029: new diagnose skill"; then ok "AC-29.8 CHANGELOG spec 029 line"; else bad "AC-29.8 CHANGELOG spec 029 line"; fi
ss="$root/docs/skill-status.md"
if grep -qF "| review-code | 1 | copied | Spec 016: code mode; bug mode moved to diagnose (spec 029) |" "$ss"; then ok "AC-29.8 skill-status review-code row"; else bad "AC-29.8 skill-status review-code row"; fi
if grep -qF "| diagnose | 2 | done | New: one red command before any hypothesis; replaces review-code's bug mode (spec 029) |" "$ss"; then ok "AC-29.8 skill-status diagnose row"; else bad "AC-29.8 skill-status diagnose row"; fi
if grep -qF -- "- \`diagnose\` finds a bug's cause from one red command before any hypothesis. Its test: \`bash scripts/test_diagnose.sh\`." "$root/README.md"; then ok "AC-29.8 README line"; else bad "AC-29.8 README line"; fi
if grep -qF "and \`review-code\` (a code diff). Each" "$root/GLOSSARY.md"; then ok "AC-29.8 GLOSSARY review-code"; else bad "AC-29.8 GLOSSARY review-code"; fi

echo "$fails failed"
[ "$fails" = "0" ]
