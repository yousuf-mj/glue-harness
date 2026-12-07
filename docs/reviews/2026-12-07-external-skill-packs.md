# External skill packs compared with Glue

Date: 2026-12-07. Sources: `cursor/plugins` (pstack 0.15.51), `mattpocock/skills`, `addyosmani/agent-skills`, cloned at HEAD on this date.

## Summary

Glue already leads on the pipeline: specs with acceptance-criterion IDs, TDD with mutation checks, parallel build waves and debriefs, profiles, and hooks. None of the three packs beats it end to end.

The gaps are in three places:
- **Proof.** Glue's reviews and lessons rely on reasoning. The other packs make reviewers prove findings and turn lessons into checks.
- **Diagnosis and hand-off.** Glue has no "reproduce first" bug skill and no single-build hand-off.
- **Repo hygiene.** Glue has no CI to catch broken frontmatter or drift. Text is repeated across skills and has already drifted.

## How each pack differs

| Pack | Philosophy | Best idea for Glue |
|---|---|---|
| pstack (Lauren Tan, Cursor) | "Go deep first". Anti-spec, agents run in parallel, findings must be proven | `interrogate`: a finding survives only if a rerun command proves it |
| Matt Pocock | Small skills that compose, shared language, red-green loops | `diagnosing-bugs`: no hypothesis until one command goes red on the bug |
| Addy Osmani | Google-style lifecycle, checklists, evals | `floor-guard`: flag every change that lowers the quality bar |

## Gaps confirmed in Glue's files

- `goldfish-review/SKILL.md:24`: second-model reviewer says "Skip silently if none is available" and has no read-only sandbox rule.
- `goldfish-review/SKILL.md:33` uses blocker / major / nit, but `orchestrate-build/SKILL.md:56` tells builders to fix "Critical and Required" findings. These labels don't match.
- The `Pipeline:` line differs across 11 skills. `retro`, `roadmap`, `ui-design` and `devex-design` leave out `shape`, and `build-from-spec`, `elephant-plan` and `write-spec` give a shorter chain.
- The "Tell Glue" block is copied into 15 skills.
- There's no `.github/` folder. The last two fixes (`f828d70`, `317e261`) were frontmatter breakages that a CI parse would have caught.

## Improvement shortlist (ranked)

| # | Improvement | Source | Glue file | Effort |
|---|---|---|---|---|
| 1 | CI that parses skill frontmatter and checks doc drift (README counts, cross-skill section references) | Pocock `scripts/check-frontmatter.mjs`, Cursor `scripts/check-pstack-docs.mjs` | new `.github/workflows/`, `scripts/` | S |
| 2 | Proven findings: each code or bug finding gives a command, its output and the expected output, and a verifier drops anything it can't reproduce | pstack `skills/interrogate` | `goldfish-review` (code, bug, triage) | S |
| 3 | Quality-bar guard: scan the diff for lowered thresholds, skipped or deleted tests, silenced checkers and empty catches. "Loosening should be loud" | Osmani `references/floor-guard.md` | `build-from-spec` §3, goldfish Standards lens | S |
| 4 | Quick consistency fixes: one severity scale, one canonical pipeline line, "Tell Glue" kept in one place and pointed to | Pocock `writing-for-agents` | `orchestrate-build`, 11 skills, `add-to-glue` | S |
| 5 | Diagnose skill: a red-capable command first, then minimise, then 3–5 falsifiable hypotheses, with tagged debug logs | Pocock `diagnosing-bugs` | goldfish bug mode, or a new `diagnose` skill | M |
| 6 | Enforcement ladder in retro: structure, then lint or type, then test, then docs. A mechanical mistake gets a check, and only judgement calls become prose. Hunt for instructions that do nothing | pstack `correct`, Pocock `retro` | `retro` §3–4 | M |
| 7 | Grilling mechanics: only ask questions whose prerequisites are settled, give facts to a subagent instead of the user, word questions so "yes" accepts the recommendation | Pocock `grilling` | `elephant-plan` §2, `shape`, `quick-spec` | S |
| 8 | Second model, done safely: read-only sandbox, prompt sent on stdin, skips announced | Osmani `doubt-driven-development` | `goldfish-review` | S |
| 9 | Routing evals: cases run with and without the plugin, plus a "stays quiet" case. Target pairs that get confused: owl / add-to-glue / journal, quick-spec / elephant-plan | Osmani `evals/plugin/` | new `evals/`, `description:` lines | M |
| 10 | Handoff skill for a single build: timestamped, refers to artifacts by path, includes a "may have moved on" warning | Pocock `handoff`, pstack `pause-safely` | new `core/skills/handoff/`, pointer from `owl` | S |

Worth folding in later:
- Rubric-first divergence in `discover` and `shape` (pstack `arena`).
- Proof ladder in the PR Risk section (pstack `blast-radius`).
- Three-part ADR test (Pocock `domain-modeling`).
- Definition of done and on-call questions (Osmani).
- A per-repo verify skill (pstack `create-verification-skill`).
- `.out-of-scope/` for rejected ideas.

## Don't copy

- **"Never ask the human"** (pstack) and **"must invoke on 1% chance"** (Osmani). Both clash with `me` and `owl`.
- **No specs and auto-merge** (pstack). These would undo the spec gate and the user's control of merges.
- **Personas that always praise, stack-specific numbers in core, very large skill files and hooks-only features.** They break goldfish's findings-only rule and ADR 0001, and the Claude app doesn't run hooks.
- **Batched questions and no question tool** (Pocock). These break `me`'s one-topic, multiple-choice rule.
- **Reading chat transcripts** (pstack `recall`, `automate-me`). This doesn't work in the Claude app and is a privacy risk for work Glue.
