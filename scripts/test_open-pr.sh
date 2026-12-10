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

# T2 -> AC-23.3, AC-23.5, AC-24.9: never pushes to main, merges only through the gate, never a draft.
has "T2 never pushes to main" "Never push to \`main\`"
has "T2 merges only through the gate" "Merge only through the gate in step 4"
has "T2 never approves or closes" "Never approve or close a PR"
has "T2 not a draft" "not as a draft"
if [ -f "$skill" ] && grep -qF "Never merge" "$skill"; then echo "FAIL - T2 'Never merge' is gone (AC-24.9)"; fails=$((fails+1)); else echo "ok   - T2 'Never merge' is gone"; fi

# T3 -> AC-23.9: no build/ branch name left under core/, builders use feat/ and fix/.
hits="$(grep -rn 'build/' "$root/core" | wc -l | tr -d ' ')"
if [ "$hits" = "0" ]; then echo "ok   - T3 no build/ branch name under core/"; else echo "FAIL - T3 no build/ branch name under core/ ($hits left)"; fails=$((fails+1)); fi
ob="$root/core/skills/orchestrate-build/SKILL.md"
if grep -qF 'feat/<NN>-<slug>' "$ob" && grep -qF 'fix/<NN>-<slug>' "$ob"; then echo "ok   - T3 orchestrate-build uses feat/ and fix/"; else echo "FAIL - T3 orchestrate-build uses feat/ and fix/"; fails=$((fails+1)); fi
if grep -qF "open-pr" "$root/core/skills/build-from-spec/SKILL.md"; then echo "ok   - T3 build-from-spec names its branch by open-pr's rule"; else echo "FAIL - T3 build-from-spec names its branch by open-pr's rule"; fails=$((fails+1)); fi
bfs="$root/core/skills/build-from-spec/SKILL.md"
# T3 -> AC-25.1 to AC-25.4 (spec 025 changed this check): build-from-spec commits everything, sets only Status, writes no PR number or actual time.
if grep -qF "open the PR with \`open-pr\`, using the body above in place of its default body" "$bfs" && grep -qF "set only the row's Status now (create the row if the spec has none). Its PR and actual time are filled by \`roadmap\`'s status reconcile" "$bfs" && grep -qF "Commit everything the build changed (spec, index, review log, evidence) before calling \`open-pr\`, so the tree is clean" "$bfs" && grep -qF "The §4 review stands in for its review only if it found no blocker or major and nothing but the spec, index, review log and evidence changed after it" "$bfs" && grep -qF "major left in Review notes means the PR waits for the owner" "$bfs" && grep -qF "commits, then follows that skill's push instruction instead of running \`open-pr\`" "$bfs" && ! grep -qF "Commit the spec, index and tracker changes" "$bfs" && ! grep -qF "add its number to the tracker row" "$bfs" && ! grep -qF "After \`open-pr\` returns" "$bfs" && ! grep -qF "actual time in the reply" "$bfs" && ! grep -qF "Ask the user before pushing" "$bfs"; then echo "ok   - T3 build-from-spec commits everything and hands over to open-pr"; else echo "FAIL - T3 build-from-spec commits everything and hands over to open-pr"; fails=$((fails+1)); fi
if grep -qF 'docs/spec-<NN>-ready' "$root/core/skills/quick-spec/SKILL.md"; then echo "ok   - T3 docs/spec-<NN>-ready unchanged"; else echo "FAIL - T3 docs/spec-<NN>-ready unchanged"; fails=$((fails+1)); fi

# T4 -> AC-24.1 to AC-24.7: review, small, clean, one re-review, gate, record, reasons.
has "T4 fresh-context review with review-code" "run \`review-code\` with one fresh-context reviewer"
has "T4 100 lines" "at most 100 changed lines"
has "T4 5 files" "in at most 5 files"
has "T4 docs/ any size" "A \`docs/\` PR is small at any size"
has "T4 docs/ means every file under docs/ or specs/" "every changed file is under \`docs/\` or \`specs/\`, whatever the branch is called"
has "T4 Project list named" "(payments, auth or permissions, personal data, hard-to-reverse migrations, public contracts) is never small"
has "T4 all gates must hold" "only when all of these are true"
has "T4 gate: small and clean" "the PR is small and the review is clean"
has "T4 re-review must stay small" "If that is clean and the PR is still small"
has "T4 record before merging" "**Record:** before merging"
has "T4 checks rerun after the last push" "run them after the last push"
has "T4 merge pinned to the checked commit" "--match-head-commit <sha>"
has "T4 unattended triage" "triage the findings yourself, without the user"
has "T4 ASK or CONTEST blocks the merge" "means no merge: the PR waits for the owner"
has "T4 open PR is reviewed too" "go on to step 4 with that PR"
has "T4 Project list never small" "is never small"
has "T4 clean" "no blocker and no major"
has "T4 one re-review" "one more fresh review"
has "T4 gate: repo in profile" "the repo is in the profile's \`repos:\`"
has "T4 gate: checks passed" "local checks passed on the PR's head commit"
has "T4 gate: no conflicts" "mergeable with no conflicts"
has "T4 record comment" "Merged by open-pr: review clean (<n> nits), <lines> lines in <files> files, checks passed at <sha>."
for r in "too big: <lines> lines in <files> files" "review found <n> blockers or majors" "repo not in the profile" "checks failed" "conflicts with main"; do has "T4 reason: $r" "\`$r\`"; done
has "T4 PR merged event" "**PR merged** event"

# T5 -> AC-25.5: roadmap's reconcile fills PR and actual time; build-from-spec sets only Status.
rm="$root/core/skills/roadmap/SKILL.md"
if grep -qF "\`build-from-spec\` sets Status when a spec starts and finishes" "$rm" && grep -qF "The reconcile fills each row's PR and actual time (first commit to merge) from merged PRs, and creates missing rows" "$rm" && ! grep -qF "Status, PR and actual time from first commit to merge" "$rm"; then echo "ok   - T5 roadmap's reconcile fills PR and actual time"; else echo "FAIL - T5 roadmap's reconcile fills PR and actual time"; fails=$((fails+1)); fi

echo "$fails failed"
[ "$fails" = "0" ]
