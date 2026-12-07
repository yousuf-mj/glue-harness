# 0003: Verify skills live in the repo they verify

**Context.** make-verify writes a skill that says how to launch, drive and prove one app. At work that describes the company's app, so under ADR 0001 it can't live in the personal GitHub. Builds also run in Claude Code cloud sessions, which start from the repo and can't reach `~/glue/`.

**Decision.** A verify skill is committed in its target repo at `.claude/skills/verify-<app>/`, landed by PR. Its evidence goes to an orphan `verify-evidence` branch in the same repo, never to main.

**Consequences.** Teammates and cloud sessions get the skill with a clone, and Claude Code's `run` skill finds it. Glue core holds only the generator. Each repo gains a branch that grows with every verified build. Moving a verify skill elsewhere later means a PR per repo.
