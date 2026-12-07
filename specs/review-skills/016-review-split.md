# 016 · Split the review skill in three and retire the metaphor

Status: in-progress
Route: feature
Ships in: glue-core 0.3.0
Source: docs/reviews/2026-12-07-external-skill-packs.md, and the decisions in this spec's chat (2026-12-07)

## Scope
Move `goldfish-review` into three skills, `review-doc`, `review-design` and `review-code`, and rename `elephant-plan` to `plan`. Retire the words Goldfish and Elephant from every live file. This is a pure move: no review rule changes. Spec 017 adds the improvements on top.

## Out of scope
- Any change to review rules, lenses, severities or triage (spec 017)
- A standalone `diagnose` skill (parked)
- Fixing the drifted `Pipeline:` lines beyond the rename (shortlist #4)
- Historic records: `docs/reviews/`, `docs/builds/`, `docs/decisions/`, `CHANGELOG.md` entries before 0.3.0 and done specs stay as written

## Behaviour
- **review-doc** gets doc mode: Comprehension, Critic, Readiness with the assumption hunt, the comprehension pack for user help, and Adoption on a shape pitch or design doc. Its loop is doc mode's: re-run blocker raisers, at most 2 rounds.
- **review-design** gets stage mode and design mode with all their lenses, the stage-or-design rule and the Consistency checklist. Its loop is the same as doc mode's.
- **review-code** gets code mode (Standards, Spec, Security), bug mode unchanged, and the code loop.
- **Shared block.** The text that all three skills need sits between `<!-- shared:review -->` and `<!-- /shared:review -->`, identical in each skill. It covers fresh context, the finding format, triage and the log. The reference packs text sits between `<!-- shared:review-packs -->` and `<!-- /shared:review-packs -->`, in review-doc and review-design only.
- **Words.** "Goldfish" becomes "fresh reviewer". "Elephant" becomes "you" in the skills and "lead agent" in `GLOSSARY.md`. Text that is not part of a name keeps its meaning.
- **Callers.** Every live reference points at the new skill. `goldfish-review (design)` becomes `review-design` where it means the design phase (stage or design mode), and `review-doc (design)` where it means the design doc (the plan -> write-spec pipeline line). `goldfish-review (spec)` or doc mode becomes `review-doc`, and code mode becomes `review-code`. `elephant-plan` becomes `plan` everywhere. (Corrected during the build: doc mode reviews the design doc.)

## Contracts
- **Folders.** `core/skills/review-doc/`, `review-design/`, `review-code/` and `plan/`. `goldfish-review/` and `elephant-plan/` are deleted.
- **Descriptions (draft, reviewed at approval):**
  - review-doc: "Review a design doc, spec, shape pitch or plan with fresh-context reviewers that never saw the conversation, then triage with the user."
  - review-design: "Review one design stage (UX, UI or DevEx) or the whole design with fresh-context reviewers and screenshots, then triage with the user."
  - review-code: "Review a code diff against its spec, or diagnose a stubborn bug, with fresh-context reviewers that never saw the conversation, then triage with the user."
- **Pre-commit.** New `scripts/check-shared.py`. For each `shared:<name>` marker, every file under `core/skills/` that contains it must hold byte-identical text between the markers. On a mismatch it prints `file: shared:<name> differs from <first file>` and exits 1. Otherwise it prints `check-shared: ok`. `.githooks/pre-commit` runs it.
- **Name check.** `scripts/check-names.sh` adds `goldfish` and `elephant` to its whole-word list.
- **Version.** `core/.claude-plugin/plugin.json` goes to 0.3.0. The CHANGELOG says the old skill names are gone and gives the new ones.

## Acceptance criteria
- AC-16.1 The four new skill folders exist with the names and descriptions above, and `goldfish-review/` and `elephant-plan/` are gone.
- AC-16.2 Every mode, lens prompt, rule and loop from `goldfish-review` appears word for word in exactly one new skill, or in a shared block. The only edits are the metaphor words and the cross-skill names.
- AC-16.3 `plan/SKILL.md` matches `elephant-plan/SKILL.md` except for the name and metaphor words.
- AC-16.4 `bash scripts/check-names.sh` passes with `goldfish` and `elephant` on the list.
- AC-16.5 `git grep -n -i "goldfish\|elephant" -- core profiles README.md GLOSSARY.md docs/skill-status.md` returns nothing.
- AC-16.6 `python3 scripts/check-shared.py` passes on the tree. It fails with the message above when one copy of a shared block is edited.
- AC-16.7 `python3 scripts/check-frontmatter.py` passes, and the pre-commit hook runs all three checks.
- AC-16.8 glue-core is 0.3.0, with a CHANGELOG entry listing old → new names.

## Tests
- T1 → AC-16.6: `scripts/test_check-shared.sh`. Identical blocks pass, an edited copy fails with the message, and a file with no markers is ignored.
- T2 → AC-16.4, AC-16.5, AC-16.7: run the three checks and the `git grep`.
- T3 → AC-16.2, AC-16.3: hand check with `git diff --word-diff` of the old file against each new file (shown in the PR).
- T4 → AC-16.1, AC-16.8: read the folders, `plugin.json` and CHANGELOG.

## Files likely to change
`core/skills/{review-doc,review-design,review-code,plan}/SKILL.md` (new); `goldfish-review/` and `elephant-plan/` (deleted); the callers `build-from-spec`, `orchestrate-build`, `quick-spec`, `write-spec`, `discover`, `shape`, `ux-design`, `ui-design`, `devex-design`, `quick-design`, `roadmap`, `retro`, `sign-off` and `writing`; `scripts/check-shared.py`, `scripts/test_check-shared.sh`, `scripts/check-names.sh`, `.githooks/pre-commit`, `core/.claude-plugin/plugin.json`, `CHANGELOG.md`.

## Docs and guides to update
- `GLOSSARY.md`: replace the Goldfish and Elephant entries with "fresh reviewer" and "lead agent", and add the three review skills.
- `README.md`: the Rules line about local checks gains `check-shared.py`. Nothing else changes, because the README names no review skill.
- `docs/skill-status.md`: the rows for the old names become rows for the four new names.
