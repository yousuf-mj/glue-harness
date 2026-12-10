#!/usr/bin/env bash
# Tests for spec 023 (open-pr skill). Run: bash scripts/test_open-pr.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
skill="$root/core/skills/open-pr/SKILL.md"
fails=0
has(){ if [ -f "$skill" ] && grep -qF -- "$2" "$skill"; then echo "ok   - $1"; else echo "FAIL - $1 (missing [$2])"; fails=$((fails+1)); fi; }

# T1 -> AC-23.2: five prefixes, each defined, both example names, the length limit.
has "T1 hotfix/ defined" "| \`hotfix/\` | An urgent fix to something broken on \`main\` |"
has "T1 fix/ defined" "| \`fix/\` | A bug fix |"
has "T1 docs/ defined" "| \`docs/\` | Docs and specs only |"
has "T1 chore/ defined" "| \`chore/\` | Versions, scripts and upkeep |"
has "T1 feat/ defined" "| \`feat/\` | Any other new or changed behaviour"
has "T1 3-digit spec number" "3-digit number"
has "T1 first row wins, feat/ last" "\`feat/\` is the fallback"
has "T1 example from a spec" "feat/022-glue-on-notion"
has "T1 example without a spec" "feat/ui-design-standards"
has "T1 50-character limit" "50 characters"

# T2 -> AC-23.3, AC-23.5: never pushes to main, never merges, never a draft.
has "T2 never pushes to main" "Never push to \`main\`"
has "T2 never merges" "Never merge"
has "T2 not a draft" "not as a draft"

# T3 -> AC-23.9: no build/ branch name left under core/, builders use feat/ and fix/.
hits="$(grep -rn 'build/' "$root/core" | wc -l | tr -d ' ')"
if [ "$hits" = "0" ]; then echo "ok   - T3 no build/ branch name under core/"; else echo "FAIL - T3 no build/ branch name under core/ ($hits left)"; fails=$((fails+1)); fi
ob="$root/core/skills/orchestrate-build/SKILL.md"
if grep -qF 'feat/<NN>-<slug>' "$ob" && grep -qF 'fix/<NN>-<slug>' "$ob"; then echo "ok   - T3 orchestrate-build uses feat/ and fix/"; else echo "FAIL - T3 orchestrate-build uses feat/ and fix/"; fails=$((fails+1)); fi
if grep -qF "open-pr" "$root/core/skills/build-from-spec/SKILL.md"; then echo "ok   - T3 build-from-spec names its branch by open-pr's rule"; else echo "FAIL - T3 build-from-spec names its branch by open-pr's rule"; fails=$((fails+1)); fi
if grep -qF 'docs/spec-<NN>-ready' "$root/core/skills/quick-spec/SKILL.md"; then echo "ok   - T3 docs/spec-<NN>-ready unchanged"; else echo "FAIL - T3 docs/spec-<NN>-ready unchanged"; fails=$((fails+1)); fi

echo "$fails failed"
[ "$fails" = "0" ]
