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
- Second model: run one reviewer per round on another model only when the user asks for it. A different model has different blind spots. Write the reviewer prompt to a file, pipe it in on stdin, and run the CLI read-only: `codex exec --sandbox read-only < prompt.md` or `gemini --approval-mode plan < prompt.md`. If the CLI is missing or fails, say `Second model not run: <reason>` in one line.

Every reviewer returns a ranked list of only the findings that would change what gets built or how it lands with people, most severe first. There is no target count, and a short list is a good result. At most 3 nits. Each finding has: severity (blocker, major or nit, with no other labels), exact location, what is wrong, what goes wrong for a real person if it stays, and a suggested fix. A finding without a location or a consequence is dropped.

## Triage (you)
With packs, triage only findings the verifier kept or downgraded. Merge duplicates across reviewers. For each finding, check MISREAD first, then decide:
- **MISREAD**: wrong only because the input was unclear; fix the input text so the next reader can't misread it, then drop the finding
- **FIX**: valid, and you can say what goes wrong if it stays; propose the concrete change
- **CONTEST**: wrong, out of scope, or a matter of taste with no real consequence; give the reason
- **ASK**: needs the user's call (e.g. reviewers disagree, or it changes what the product does)

Expect only a minority of findings to be valuable. If nearly everything comes back FIX, your triage is too soft: look again. Decide small details yourself instead of asking. Present only the blockers, the majors and the ASK items to the user. Apply only what they approve.

## Log
Append a short record to `docs/reviews/<YYYY-MM-DD>-<slug>.md`: mode, reviewers run, counts of MISREAD / FIX / CONTEST / ASK per reviewer, and the finding most worth having. For code reviews, one line per PR in `docs/reviews/code-review-log.md` is enough. Over time this shows which lenses earn their keep.

With packs, also record each finding's rule ID and outcome: accepted, false positive, out of appetite, or missed (a problem a person found that no lens caught). `retro` uses these to update the packs: two rejections of the same kind become a narrowly worded `false-positives.md` entry, clean accepted findings replace weaker examples, and misses become new checks and test cases. A pack change applies only if the test designs in `docs/review-packs/evals/` still pass.

## Loop limit
Each skill's Loop section sets the number of rounds. If blockers remain after the last round, tell the user in one line, `Not ready: <n> blockers after <rounds> rounds`, followed by the list. Don't start another round without a yes.

Reviewers read and reason; they don't prove the product works. Tests, a real run and real users still have to do that.
<!-- /shared:review -->

Reference packs don't apply to code or bug mode: skip the "With packs" rules in triage and log.

## Mode: code (a diff)
Default base: the branch's merge-base with main. Code reviewers may explore the repo and run tests, type checks and lint, but must not edit files.

**Clean checkout.** Commit before each round, and put that commit in every reviewer and verifier prompt as the reviewed commit. Before running anything, each reviewer runs `git status --short` and `git rev-parse HEAD`. The status must be empty and HEAD must match the reviewed commit. Start the report with `Reviewed commit: <sha>`. If either check fails, stop, run nothing else and report `DIRTY CHECKOUT` with the output. Reviewers never check out, stash or reset. On `DIRTY CHECKOUT`, the lead commits or cleans the tree and reruns that reviewer once; if it fails again, stop and tell the user.

**Proof.** Every code finding also has:
- `command`: what the reviewer ran to show the problem (a test, a script, a grep). It must run the code at the finding's location; a stand-in does not count
- `output`: the lines that show the problem, with secrets redacted
- `expected`: what the spec or intent requires instead
- `new` if this change introduced it, or `pre-existing` if it is already on the base. Decide this from the diff, from `git show <base>:<path>`, or in a separate `git worktree add` at the base. A pre-existing finding is capped at major and never blocks this change.

A finding the reviewer could not run (a missing tool counts) is marked `reasoned, not run`, with no `command` or `output`, and is capped at major.

Lenses:
- **Standards**: repo conventions, names from `GLOSSARY.md`, error handling, tests through public interfaces.
  - **Quality-bar guard.** Flag each of these in the diff as a major, unless the spec or PR says why: a lowered threshold (coverage, timeout, lint level); a skipped or deleted test, or a removed assertion; a silenced checker (`@ts-ignore`, `eslint-disable`, `# noqa`, `istanbul ignore`); a stub that throws, or an empty `catch`; a new entry in an allow-list or exception list.
  - **Smells** (Fowler, *Refactoring* ch. 3, as listed in Pocock's `code-review`). Each is a nit worded "possible <smell>", and a documented repo rule overrides it:
    - Mysterious Name: a name that doesn't say what the thing does or holds
    - Duplicated Code: the same logic in more than one place in the change
    - Feature Envy: a function that uses another object's data more than its own
    - Data Clumps: the same few fields or parameters always travel together
    - Primitive Obsession: a string or number standing in for a domain concept
    - Repeated Switches: the same `switch` or `if` chain on the same type in several places
    - Shotgun Surgery: one logical change needs scattered edits across many files
    - Divergent Change: one module edited for several unrelated reasons
    - Speculative Generality: abstractions, parameters or hooks the spec doesn't need
    - Message Chains: long `a.b().c().d()` navigation the caller shouldn't depend on
    - Middle Man: a class or function that mostly passes calls on
    - Refused Bequest: a subclass that ignores or overrides most of what it inherits
- **Spec**: given the diff and the spec file. Does it meet every acceptance criterion, with a test for each? Flag anything missing, and anything built that the spec didn't ask for.
- **Security** (when the diff touches auth, input handling, secrets, permissions, payments, personal data or LLM features): first list the trust boundaries the diff touches, then check each with STRIDE (spoofing, tampering, repudiation, information disclosure, denial of service, elevation of privilege). Cover injection, authz gaps, secret handling, unsafe defaults and data exposure. When the diff touches LLM features, also check:
  - model output is treated as untrusted input
  - the prompt is not used as a permission boundary
  - no secrets or other users' data go into the context
  - tool permissions are scoped, and destructive actions need confirmation
- **Performance** (when the diff touches queries, loops over collections, rendering, caching or network calls, or the spec has a performance AC): N+1 queries, repeated work inside loops, unbounded results, needless re-renders, stale or missing cache invalidation, and network calls in series that could run together. Without measured data, every finding says `potential impact`, and no figure is stated as measured.

**Verify before triage.** Spawn one fresh verifier with the reviewed commit and the findings. It runs the clean-checkout check, reruns each `command`, and keeps a finding only if the output still shows the problem. It keeps or drops; it never adds labels or changes severity. Findings marked `reasoned, not run` skip this step. Triage only what it keeps.

## Mode: bug
1. Before spawning, write your own root-cause hypothesis to a scratch note. Don't share it.
2. Spawn one reviewer with only the symptom, the repro steps and the relevant code paths: "Diagnose the root cause. Say what evidence would confirm it."
3. Compare. Agreement raises confidence; proceed. Disagreement: show the user both and gather the evidence that separates them before fixing.

## Loop
- code: after fixes, re-run the reviewer that raised the blockers. Stop when there are no blockers, or after 2 rounds.
