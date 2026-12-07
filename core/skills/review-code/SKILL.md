---
name: "review-code"
description: "Review a code diff against its spec, or diagnose a stubborn bug, with fresh-context reviewers that never saw the conversation, then triage with the user."
---

# Review code

Where it runs in the pipeline:
- On every diff: **code** mode, unless the repo names its own code review
- On stubborn bugs: **bug** mode

<!-- shared:review -->
A fresh reviewer is a reviewer with no memory of this conversation. It sees only the artifacts, so it doesn't share your blind spots. `review-doc`, `review-design` and `review-code` are the review primitives for the whole pipeline; don't stack other review skills on top of them.

## Keeping the reviewer fresh
- Spawn each reviewer as a subagent. Pass ONLY file paths (and screenshots where listed) plus the reviewer prompt.
- Never pass conversation history, your reasoning, or your opinion of the artifact.
- Tell every reviewer: "Do not read CLAUDE.md, AGENTS.md, or any memory or notes files. Work only from the files you are given and the files they link to."
- Run reviewers in parallel.
- Second model: if another model's CLI is available (e.g. Codex or Gemini), run one reviewer per round on it as well. A different model has different blind spots. Skip silently if none is available.

Every reviewer returns a ranked list of only the findings that would change what gets built or how it lands with people, most severe first. There is no target count, and a short list is a good result. At most 3 nits. Each finding has: severity (blocker / major / nit), exact location, what is wrong, what goes wrong for a real person if it stays, and a suggested fix. A finding without a location or a consequence is dropped.

## Triage (you)
With packs, triage only findings the verifier kept or downgraded. Merge duplicates across reviewers. For each finding decide:
- **FIX**: valid, and you can say what goes wrong if it stays; propose the concrete change
- **CONTEST**: wrong, out of scope, or a matter of taste with no real consequence; give the reason
- **ASK**: needs the user's call (e.g. reviewers disagree, or it changes what the product does)

Expect only a minority of findings to be valuable. If nearly everything comes back FIX, your triage is too soft: look again. Decide small details yourself instead of asking. Present only the blockers, the majors and the ASK items to the user. Apply only what they approve.

## Log
Append a short record to `docs/reviews/<YYYY-MM-DD>-<slug>.md`: mode, reviewers run, counts of FIX / CONTEST / ASK per reviewer, and the finding most worth having. For code reviews, one line per PR in `docs/reviews/code-review-log.md` is enough. Over time this shows which lenses earn their keep.

With packs, also record each finding's rule ID and outcome: accepted, false positive, out of appetite, or missed (a problem a person found that no lens caught). `retro` uses these to update the packs: two rejections of the same kind become a narrowly worded `false-positives.md` entry, clean accepted findings replace weaker examples, and misses become new checks and test cases. A pack change applies only if the test designs in `docs/review-packs/evals/` still pass.

Reviewers read and reason; they don't prove the product works. Tests, a real run and real users still have to do that.
<!-- /shared:review -->

Reference packs don't apply to code or bug mode: skip the "With packs" rules in triage and log.

## Mode: code (a diff)
Default base: the branch's merge-base with main. Code reviewers may explore the repo and run tests, type checks and lint, but must not edit files.
- **Standards**: repo conventions, names from `GLOSSARY.md`, error handling, tests through public interfaces, code smells.
- **Spec**: given the diff and the spec file. Does it meet every acceptance criterion, with a test for each? Flag anything missing, and anything built that the spec didn't ask for.
- **Security** (when the diff touches auth, input handling, secrets, permissions, payments or personal data): injection, authz gaps, secret handling, unsafe defaults, data exposure.

## Mode: bug
1. Before spawning, write your own root-cause hypothesis to a scratch note. Don't share it.
2. Spawn one reviewer with only the symptom, the repro steps and the relevant code paths: "Diagnose the root cause. Say what evidence would confirm it."
3. Compare. Agreement raises confidence; proceed. Disagreement: show the user both and gather the evidence that separates them before fixing.

## Loop
- code: after fixes, re-run the reviewer that raised the blockers.
