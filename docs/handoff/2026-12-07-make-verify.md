# Hand-over · 2026-12-07 18:10 · make-verify

## Summary
We're designing `make-verify`, a new glue-core skill. It reads a repo once and writes that repo's own **verify skill** (`.claude/skills/verify-<app>/`): how to launch, health-check, drive and tear down the app, what counts as proof, and a feature map. build-from-spec's Verify for real step then uses it, so builds in Claude Code cloud sessions (steered from the phone) prove changes the same way every time, with screenshots readable in the PR on the phone.

The design is written and has had 3 review rounds. Round 3's findings are saved but **not triaged**. No spec or code exists yet.

## Where everything is
- **Branch:** `docs/make-verify-design` on yousuf-mj/glue-harness (pushed, no PR)
- **Design doc:** `docs/designs/make-verify.md` (Status: draft)
- **ADR:** `docs/adr/0003-verify-skills-live-in-their-repo.md`
- **Review log, with round 3 findings tagged D or S:** `docs/reviews/2026-12-07-make-verify.md`
- **Glossary terms added:** verify skill, feature map, doctor, evidence commit (`GLOSSARY.md` on the branch)
- **Laptop copy of this hand-over:** `~/glue/handoff/2026-12-07-1805.md`

## Decisions made (by Yousuf unless marked)
- **Scope:** the generator, plus build-from-spec using it. No upkeep skill; other skills don't use it yet.
- **Location:** verify skills are committed in the target repo (ADR 0003).
- **No verify skill in a repo:** use today's steps and add one Noticed line. Never block.
- **Phone-first:** everything runs headless in cloud sessions; the laptop runs the same steps.
- **Surfaces in v1:** web UI and service/API. No CLI, iOS or desktop.
- **Git host:** GitHub only in v1. Work repos are on GitLab, which cloud sessions don't support.
- **Evidence:** an evidence commit on the PR branch, removed in the next commit, embedded by SHA. Those PRs are squash-merged. This replaced an earlier rolling-window branch.
- **Map upkeep:** build-from-spec updates the feature map in the same PR.
- **Failures:** sorted by cause (app broken, recipe out of date, environment missing).
- **Secrets and data:** env var names only, seed accounts, local stand-ins (preinstalled Postgres or Redis, containers, mocks).
- **Name:** `make-verify`. **Acceptance repo:** `playground-app` (private).
- **Agent recommendation, not yet confirmed:** stop design reviews after the round 3 fixes, and send spec-level detail to write-spec.

## Next steps, in order
1. **Make Glue available in the cloud.** Add glue-core at claude.ai/customize/plugins, then start a new cloud session. Plugins installed only on the laptop don't load in cloud sessions.
2. **Triage round 3.** Open the review log. Fix the 2 blockers and the D items in `docs/designs/make-verify.md`. Leave the S items for write-spec. One decision is still open: per-build `verify-evidence/<branch>` branches versus evidence commits plus squash (the Critic raised it twice). Commit to `docs/make-verify-design`.
3. **Slice 0, the cloud spike, with Yousuf** in a cloud session on `playground-app`. Record:
   - what `git remote -v` shows
   - that `gh pr list` fails and `gh api repos/<owner>/<repo>/pulls` works
   - which env var marks a cloud session
   - whether glue-core loads and how its script paths resolve
   - whether the squash-only settings change works through the proxy
   - whether SHA-pinned images render in the GitHub mobile app (push one evidence pair, open a PR through REST, view it on the phone)
   Write the answers into the design's sections 3.0 and 3.4, then close the PR.
4. **Approve the design**, then open a docs PR for the branch and merge it.
5. **Run write-spec** for slices 1–3, then review-doc on the specs, then build-from-spec slice by slice.

## Prompt to paste into a cloud session on glue-harness
> Check out `docs/make-verify-design`. Read `docs/handoff/2026-12-07-make-verify.md`, then carry on from step 2 of "Next steps".

## Time
- **Used (measured):** about 3 h 20 min on planning and review, 14:47–18:10, from commit times. This is a lower bound.
- **Remaining (estimate):** about 8.5–11 h agent time for slices 0–4, plus write-spec. Shipping slices 1 and 3 before slice 2 gets the web path working about 1–1.5 h sooner.

## Other open loops
- End of day: re-upload the changed glue-core skill folders to the Claude app, and run `/update-glue` on the laptop (installed 0.3.2, main is 0.3.3).
- Not from this session, still only on the laptop: untracked `docs/builds/` in the main checkout, and six old local agent branches (`claude/*`, `worktree-agent-*`).
