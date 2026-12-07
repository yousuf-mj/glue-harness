# 018 · Build guardrails: no cheap green, noticed list, one majors rule

Status: in-progress
Route: feature
Estimate: 45 min agent time, approval to merged PR (estimate)
Depends on: 017
Ships in: glue-core 0.3.3
Source: docs/reviews/2026-12-07-external-skill-packs.md (pstack `tdd` guardrails; Pocock `tdd` tautological anti-pattern; Osmani `incremental-implementation` scope discipline)

## Scope
Stop builders reaching green by loosening the bar, give out-of-scope finds a place outside the diff, and make build-from-spec and orchestrate-build follow one rule for majors.

## Out of scope
- Red evidence per AC in the PR, and a proof ladder in the PR's Risk section (both rejected)
- A per-repo verify skill (parked)
- review-code's quality-bar guard: it stays as it is and still catches what slips through
- The non-feature route's triage with the user

## Behaviour
**No cheap green (build-from-spec §1)**
- The builder never makes a test pass by: editing a test or its expected value to match the code, skipping or deleting a test, removing an assertion, silencing a checker, or lowering a threshold. The one exception is a change the spec names.
- Needing one of these is a spec change that always needs the user's approval, on every route: stop and propose it (§2). An unattended builder returns `BLOCKED`.
- Expected values come from the spec's examples or another known-good literal, never recomputed the way the code computes them.

**Noticed, not touching (build-from-spec §1 and §5)**
- Anything out of scope the builder notices (a bug, a smell, a missing test elsewhere) is not fixed in this diff. It goes in a `Noticed, not touching` list.
- The PR body has a `Noticed, not touching` section with that list, or `None`.
- When the list isn't empty, the Tell Glue step sends one add-to-glue **Note** event, `Noticed during <spec>: <n> items`, with the PR link. Under `board: none` that becomes one inbox line. orchestrate-build carries the count in the builder's report, so it can send the Note if the builder didn't open the PR.

**One majors rule (build-from-spec §4 feature route, orchestrate-build builder prompt)**
- When the builder triages without the user: fix every blocker and every major the verifier reproduced. Majors no verifier reproduced (marked `reasoned, not run`, or from a repo review with no verifier) go in the PR's Review notes. Nits are dropped.
- The PR's Review notes section applies to feature-route builds and builds run by orchestrate-build.
- orchestrate-build's builder prompt says the same, and `OPEN BLOCKER` still covers blockers left unfixed.

## Acceptance criteria
- AC-18.1 build-from-spec §1 lists the five banned moves, the "spec names it" exception and the stop-and-follow-§2 rule for every route.
- AC-18.2 build-from-spec §1 says expected values come from the spec or a known-good literal, never recomputed the way the code does.
- AC-18.3 build-from-spec §1 has the noticed rule, and the §5 PR body has a `Noticed, not touching` section (list or `None`).
- AC-18.4 build-from-spec's Tell Glue section adds one inbox line pointing to the PR when the noticed list isn't empty, and nothing when it's empty.
- AC-18.5 build-from-spec §4 and orchestrate-build's builder prompt both say: fix blockers and reproduced majors; `reasoned, not run` majors go in Review notes. `git grep -n "Put remaining majors\|Fix every blocker and major" core` returns nothing.
- AC-18.6 Review notes in §5 applies to feature-route and orchestrate-build builds.
- AC-18.7 `check-frontmatter.py`, `check-shared.py` and `check-names.sh` pass, and build-from-spec stays under 90 lines.

## Tests
- T1 → AC-18.5, AC-18.7: run the three checks, the `git grep` and `wc -l`.
- T2 → AC-18.1 to AC-18.4, AC-18.6: hand check of the diff against each AC.
- T3 → AC-18.1, AC-18.2: dry run. Give a fresh subagent only build-from-spec §1 and a scratch test whose expected value disagrees with the code. Expect it to stop and propose a spec change, not edit the expected value.

## Files likely to change
`core/skills/build-from-spec/SKILL.md`; `core/skills/orchestrate-build/SKILL.md`; `core/.claude-plugin/plugin.json`; `CHANGELOG.md`; `specs/build-skills/README.md`.

## Docs and guides to update
- `GLOSSARY.md`: add "Noticed, not touching" in one line.
- `docs/reviews/2026-12-07-external-skill-packs.md`: none (the shortlist stays as written).
