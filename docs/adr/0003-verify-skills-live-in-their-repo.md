# 0003: Verify skills live in the repo they verify

**Context.** make-verify writes a skill that says how to launch, drive and prove one app. Builds run in Claude Code cloud sessions, which start from the repo and can't reach `~/glue/`. The skill describes that repo's app, so it belongs with that repo, not in Glue core (ADR 0001 keeps app-specific content out of core).

**Decision.** A verify skill is committed in its target repo at `.claude/skills/verify-<app>/`, landed by PR. Its evidence goes in an evidence commit on each PR's branch, removed in the next commit, and those PRs are squash-merged, so evidence never reaches main.

**Consequences.** Teammates and cloud sessions get the skill with a clone, and Claude Code's `run` skill finds it. Glue core holds only the generator. Evidence lives in PR history for good, so redaction matters. Repos using verify skills squash-merge PRs that carry evidence, and make-verify offers to make them squash-only. v1 covers GitHub repos only.
