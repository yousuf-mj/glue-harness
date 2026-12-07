# 017 · Review improvements: proof, plumbing and lenses

Status: done
Route: feature
Depends on: 016
Ships in: glue-core 0.3.1
Source: docs/reviews/2026-12-07-external-skill-packs.md (pstack `interrogate`; Osmani `code-review-and-quality`, `doubt-driven-development`, `floor-guard`, `security-auditor`, `web-performance-auditor`; Pocock `code-review`)

## Scope
Make review-code findings provable and add four lenses. Tighten the shared triage and second-model rules in all three review skills, and use one severity scale across Glue.

## Out of scope
- A new bug process (`diagnose` stays parked)
- Changes to reference packs, their verifier or evals
- Design and doc reviewers running commands: proof applies to review-code only

## Behaviour
**Proof (review-code)**
- Every code finding gives `command`, `output` (the lines that show the problem, with secrets redacted) and `expected`, meaning what the spec or intent requires. A finding the reviewer could not run is marked `reasoned, not run` and is capped at major.
- Before triage, one fresh verifier reruns each `command` and keeps a finding only if the output still shows the problem. Findings marked `reasoned, not run` skip this step.
- Before running anything, a reviewer checks that `git status --short` is empty and that `git rev-parse HEAD` matches the reviewed commit, and names that commit in its report. If either check fails, it stops and reports `DIRTY CHECKOUT`.
- Each finding is labelled `new` if the change introduced it, or `pre-existing` if it was already on the base. A pre-existing finding never blocks this change.

**Plumbing (shared block, all three skills)**
- **Severity:** blocker, major or nit, with no other labels. orchestrate-build's builder prompt says "Fix every blocker and major review finding" instead of "Critical and Required", and `OPEN REQUIRED` becomes `OPEN BLOCKER`.
- **Second model:** it runs only when the user asks for it. When it runs: write the prompt to a file, pipe it in on stdin, and run the CLI read-only (`codex exec --sandbox read-only`, `gemini --approval-mode plan`). If the CLI is missing or fails, say `Second model not run: <reason>` in one line. This replaces "Skip silently".
- **Triage:** a new class, MISREAD, for a finding that is wrong only because the input was unclear. Fix the input text, then drop the finding. MISREAD is checked before FIX, CONTEST and ASK.
- **Loop limit:** if blockers remain after the last round, tell the user in one line: `Not ready: <n> blockers after <rounds> rounds`, followed by the list. Don't start another round without a yes.

**Lenses (review-code)**
- **Standards** gains a quality-bar guard. Flag each of these in the diff: a lowered threshold; a skipped or deleted test or a removed assertion; a silenced checker (`@ts-ignore`, `eslint-disable`, `# noqa`, `istanbul ignore`); a throwing stub or empty `catch`; a new entry in an allow-list or exception list. Each is a major unless the spec or PR says why.
- **Standards** gains Fowler's 12 smells from Pocock's list, each one written as a single line. Each is a nit, worded "possible <smell>", and a documented repo rule overrides it.
- **Security** starts by listing trust boundaries and checks each with STRIDE. When the diff touches LLM features, it also checks: model output treated as untrusted, the prompt not used as a permission boundary, no secrets or other users' data in the context, and tool permissions scoped with confirmation for destructive actions.
- **Performance** (new) runs when the diff touches queries, loops over collections, rendering, caching or network calls, or the spec has a performance AC. Without measured data, every finding says `potential impact`, and no figure is stated as measured.

## Acceptance criteria
- AC-17.1 The review-code finding format has `command`, `output`, `expected` and `new | pre-existing`. A finding marked `reasoned, not run` is never a blocker.
- AC-17.2 review-code has the verifier rerun step and the clean-checkout check with `DIRTY CHECKOUT`.
- AC-17.3 The shared block holds blocker / major / nit, MISREAD (checked first), the second-model rule above and the `Not ready:` line. `check-shared.py` passes.
- AC-17.4 orchestrate-build's builder prompt uses "blocker and major" and `OPEN BLOCKER`. `git grep -n "Critical and Required\|OPEN REQUIRED" core` returns nothing.
- AC-17.5 review-code has the quality-bar guard list, the 12 smells, the STRIDE and LLM checks, and the Performance lens with its triggers and `potential impact` rule.
- AC-17.6 No new rule tells design or doc reviewers to run commands.
- AC-17.7 Every review skill stays under 140 lines. If one goes over, its lens prompts move to `lenses.md` in the same folder, and the skill links to it.

## Tests
- T1 → AC-17.3, AC-17.4: run `check-shared.py` and the `git grep`.
- T2 → AC-17.1, AC-17.2, AC-17.5: dry run. On a scratch branch with a skipped test, an `eslint-disable` and a real off-by-one error, run review-code. Expect the off-by-one with a command and output, both quality-bar hits as major, and the report naming the reviewed commit.
- T3 → AC-17.2: the same run with an uncommitted edit. Expect `DIRTY CHECKOUT`.
- T4 → AC-17.6, AC-17.7: hand check of review-doc and review-design, and `wc -l`.

## Files likely to change
`core/skills/review-code/SKILL.md` (and `lenses.md` if needed); the shared block in `review-doc`, `review-design` and `review-code`; `core/skills/orchestrate-build/SKILL.md`; `core/.claude-plugin/plugin.json`; `CHANGELOG.md`.

## Docs and guides to update
- `GLOSSARY.md`: add MISREAD to the triage entry.
- `docs/reviews/code-review-log.md`: no format change. New entries may add `pre-existing` counts.

## Findings
- review-code's loop had no round limit, so "after the last round" had no meaning there. It now stops after 2 rounds, like review-doc and review-design.
- A pre-existing finding is capped at major, so that no blocker count (`Not ready:`, `OPEN BLOCKER`) includes it.
- The fresh review and the T3 dry run found the clean-checkout check had no lead step. review-code now says: commit before each round, pass the reviewed commit to every reviewer and verifier, start the report with `Reviewed commit: <sha>`, never check out or stash in the shared tree, and on `DIRTY CHECKOUT` commit or clean and rerun once.
- `GLOSSARY.md` had no triage entry, so Triage and Severity entries were added.
- One severity scale: "R4 is always minor" in the packs block and "minor fixes" and "Required WCAG blocker" in sign-off now use nit and blocker.
- Open: build-from-spec (`Route: feature`) puts remaining majors in the PR as notes, while orchestrate-build's builder prompt now says to fix every blocker and major. The two should agree in a later spec.
- The T2 dry run showed a stand-in command (Python standing in for missing node) passed as proof until the verifier dropped it, and the verifier invented a "minor" label. review-code now says a `command` must run the code at the location, a missing tool means `reasoned, not run`, and the verifier only keeps or drops.
