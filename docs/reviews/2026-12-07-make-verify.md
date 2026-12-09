# Review log: make-verify design (doc mode)

Design: [docs/designs/make-verify.md](../designs/make-verify.md), branch `docs/make-verify-design`.

## Rounds
| Round | Reviewers | Findings | Outcome |
|---|---|---|---|
| 1 | Comprehension, Critic, Readiness | 34 raw, 20 distinct (4 blockers) | FIX 14, ASK 2 (GitHub only; evidence commits + squash, both decided by Yousuf), CONTEST 1 (design-sync sharing: out of scope), MISREAD 0 |
| 2 | Critic, Readiness | 4 blockers, 14 majors | All 4 blockers fixed (shipped scripts, test switch, REST PR actions, host check via API); majors fixed |
| 3 | Critic, Readiness | 2 blockers, about 20 majors | Triaged 2026-12-09 after the profile change (work: laptop, local; personal: laptop+cloud). Shared D items FIXED in the design. Cloud-only items DEFERRED to slice 0. S items go to write-spec. See below |

Finding most worth having so far: the cloud GitHub proxy blocks GraphQL, so `gh pr` fails in cloud sessions and every PR action must use REST (round 2, Critic).

## Round 3: open findings (to triage)
Recommendation: fix the blockers and the design-level majors marked **D**; send the ones marked **S** to write-spec, because they are spec detail.

**Blockers (Readiness)**
1. **D** The text-and-links fallback for images is not defined, yet section 9 says both outcomes are. Add its exact PR-body shape to 3.4, or make slice 0 edit 3.4 before write-spec.
2. **S/D** The dry-run harness can't run as written: test-mode answers for the question tool, merging the verify skill onto the bare repo's main before Seam 4, a lock-wait override, and recording the chosen port.

**Design-level majors (D)**
- glue-core is a user-scope plugin, and **user-scope plugins don't load in cloud sessions**. It must be added at claude.ai/customize/plugins, and script paths must resolve from the skill folder. Add to 3.0 and slice 0 (Critic 6).
- The regression pass grows with the map, and there's no "fails on main too" category, so builders would fix out-of-scope code. Limit it to matching features plus one smoke feature, and add the category with a Noticed line (Critic 1).
- Verify lock: use atomic `mkdir` with PID, time and branch; break stale locks; on timeout return `BLOCKED`, not "carry on"; the 10-minute wait is longer than the shell timeout. Consider orchestrate-build serialising instead (Critic 2, Readiness 8).
- Redaction: scan every non-PNG file (including `summary.md`), read env names through `--skill-dir`, read `.env*` values on the laptop, and add a leak runbook (rotate first, then GitHub Support) (Critic 3, Readiness 5).
- Public repos: unattended builds must not commit image evidence. Add `Visibility:` to the verify skill, and use text-only evidence on public repos unless opted in (Critic 4).
- "Never rebase" can't be followed from the phone. Check `git merge-base --is-ancestor <evidence-sha> HEAD` before close-out and merge. Critic again suggests per-build `verify-evidence/<branch>` branches as the simpler option; decide explicitly (Critic 5).
- Test switch: an env var doesn't persist across Bash calls. Detect dry-run from a local or `file://` origin instead, in both make-verify and build-from-spec (Critic 7).
- Refresh must run steps 4–6 and drive every feature; branch names need a date suffix, because the cloud proxy can't delete branches (Critic 8, Readiness 10).
- Playwright source: the verify skill ships `scripts/package.json` with a pinned `playwright-core` and `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD` (Critic 9).
- Skill selection: include workspace dependencies in `Covers:`; add `check-verify-skill.py --match`; use a different Noticed line when skills exist but none match (Critic 10).
- Squash settings may need admin rights the proxy lacks. Treat missing fields as unknown, and add the PATCH to the slice 0 spike (Critic 11).
- Name the signal for "cloud session" (for example `CLAUDE_CODE_REMOTE`) and add it to slice 0 (Readiness 7).
- Seam 4 dry runs would write to the real Glue board: fixture specs need `Status: approved`, and the dry runs need no profile (`board: none`) (Readiness 3).
- Set `disable-model-invocation: true` on make-verify (Critic nit 14).

**Spec detail (S), for write-spec:** sample app stack, routes and seed user (Readiness 4); redact CLI and exit codes (Readiness 5); a `Surface:` line, index link format, kebab-case IDs (Readiness 6); slice 2's own seam (Readiness 9); SSH remote parsing; "start a new session" after env changes, and network secrets for API keys; `Merge: squash` always vs only without squash-only; scanning `summary.md`.

## Round 3: triage outcome (2026-12-09)
Decision (Yousuf): defer the cloud-only items; fix the shared ones now.

**Fixed in the design (apply to both profiles):** dry-run detection from a local `origin` instead of an env var; dry-run harness details (question-tool answers in the prompt, merge onto the bare repo's main before Seam 4, lock-wait file, recorded port); regression pass limited to named features plus one smoke feature, with a "fails on main too" category; atomic verify lock with stale-lock breaking and `BLOCKED` on timeout; redaction of every non-PNG file, env names via `--skill-dir`, `.env*` values on the laptop, leak runbook; refresh reruns steps 4 to 6 and drives every feature; pinned `playwright-core`; `Covers:` includes workspace dependencies and `check-verify-skill.py --match`; separate Noticed line when skills exist but none match; Seam 4 fixture specs `Status: approved` with no profile; `disable-model-invocation: true` on make-verify.

**Deferred to slice 0 and the personal cloud path (`pr-commit`):** the text-and-links image fallback shape (blocker 1); adding glue-core at claude.ai/customize/plugins and script path resolution; per-build `verify-evidence/<branch>` branches versus evidence commits plus squash (Critic raised it twice; still undecided); the "never rebase" rule and the `merge-base --is-ancestor` check; text-only evidence on public repos and a `Visibility:` line; squash settings needing admin rights through the proxy; the cloud-session signal (for example `CLAUDE_CODE_REMOTE`); date suffixes on branch names because the proxy can't delete branches.

**Still for write-spec (S):** unchanged from the list above.
