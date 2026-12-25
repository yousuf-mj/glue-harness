---
name: "build-from-spec"
description: "Build one approved spec file test-first, tracing every test to its acceptance criteria, verify it for real, run review-code against the spec, and write the PR. Refuses to build without an approved spec."
---

# Build From Spec

The spec is the only source of truth. Build exactly what it says: nothing missing, nothing extra. For full-pipeline specs, run in a fresh session given only the spec path, so the build depends on the spec and not on planning chatter. Specs marked `Route: feature` can be built in the same session.

**First, read Fox's engineering playbook** (`../fox/references/playbook-engineering.md`) and apply the entries that fit this stage.

## 0. Gate
- Input: a path to one spec file, in `specs/<feature>/` or the spec folder the repo uses.
- If there is no spec, or its status isn't `approved` (or the repo's equivalent, such as `ready`), stop. Tell the user to run `write-spec` or `quick-spec` (or to approve the spec). Do not build from a design doc, a ticket or the conversation.
- Lead mode (`me`): the project's build plan doc counts as an approved spec. Its "done when" lines are the acceptance criteria, and every other step here applies as written.
- If any spec it depends on isn't `done`, stop and say which.
- Read the spec, the index if there is one, `GLOSSARY.md` if there is one, and the files it links to. If anything blocks a first-pass build, stop and ask; don't guess.
- Work on a branch named by `open-pr`'s rule: `feat/<NN>-<slug>`, or `fix/<NN>-<slug>` for a fix spec, where `<NN>` is the spec file's 3-digit number (`feat/023-open-pr`).
- **Real input first.** If the spec has the code read an outside file or feed (a bank statement, an export, an API response), get one real sample of each format before you write the reader. If the repo has none, ask the user for one and keep a redacted copy as a test fixture. With no sample, stop: a reader built from a guessed format can't be called done.
- Find the test, type-check and lint commands (package scripts, Makefile, CI config).
- Set the spec to `Status: in-progress`, and mark its tracker row as started if `.agents/tracker.md` exists.
- List your steps with an estimate for each, in agent time. Start every turn-end recap with `Step N of M: <step>, est <time>` and what's running, so the user can see progress without opening the session.

## 1. Red, green, refactor, per acceptance criterion
Work through the spec's test cases in order. Write only the tests the spec lists; an extra test needs a one-line reason in the PR. If the repo writes down test rules (layers, an E2E budget, what not to assert), follow them. Each AC gets **one owning test at the lowest layer that can prove it**: a pure function before a service, a service before a screen, a screen before a browser journey. Don't prove the same behaviour again at a higher layer. For each test case:
1. Write the failing test through the public interface at the seam the spec names. Reference the AC IDs in the test name or a comment (e.g. `AC-003.2`). Add it to the existing test file and helpers for that module before creating a new file. When cases share a shape, use one table-driven test.
2. Run it. Confirm it fails for the right reason.
3. Write the minimum code to pass it.
4. Run that test file. Before each commit, run the repo's changed-tests check if it has one (for example `npm run check:changed`), otherwise the unit suite. Run browser/E2E only for the journey the spec names, once at the end.
5. Refactor while green. Use the names from `GLOSSARY.md` and the exact contracts from the spec.
6. Commit, naming the spec and the ACs covered.

**No cheap green.** Never make a test pass by editing a test or its expected value to match the code, skipping or deleting a test, removing an assertion, silencing a checker, or lowering a threshold, unless the spec names that change. Needing one is a spec change that always needs the user's approval, on every route: stop and propose it (§2). An unattended builder returns `BLOCKED`. Expected values come from the spec's examples or another known-good literal, never recomputed the way the code computes them.

**Noticed, not touching.** Don't fix anything out of scope that you notice (a bug, a smell, a missing test elsewhere). Add it to a `Noticed, not touching` list for the PR.

**No scope guards in tests.** Don't write tests that diff against `origin/main` or a merge base, or that check other files are untouched. They pass on your branch and fail on every branch after it. If the spec has an AC like that, check it against the PR diff and record the result in the PR, not as a test.

## 2. Spec changes during the build
If the spec turns out wrong or incomplete, stop coding. Propose the change to the user. Once they approve, update the spec first (and the design doc if the change affects it), then continue. Never let code silently diverge from the spec. Small choices the spec left open don't need a stop: make them and list only those that change behaviour.

For `Route: feature` specs, a correction that stays within the agreed scope doesn't need a stop: update the spec, carry on, and note the change in the PR. A §1 cheap-green change always needs a stop. Stop and ask if scope changes. If the work turns out to touch anything on the Project list in `quick-spec`, or no longer fits one slice, stop and recommend the full pipeline.

## 3. Verify for real
- Merge the latest main into the branch first, so you test what will actually land.
- Run the repo's per-PR check locally on that commit (its changed-tests check if it has one, otherwise the full suite), plus type check and lint, and the E2E journey the spec names, if any. All must pass. Repos that run the full suites at deploy don't need them per PR. Don't rely on hosted CI, and give the commit you tested in the PR.
- Check traceability: every AC in the spec has one owning passing test. List any gaps and close them. If an AC has tests at more than one layer, keep the second only if it proves something the first can't, and say what.
- Mutation-check each new guard (permission check, validation, state rule, transaction), never with uncommitted fixes in the tree: commit, invert the guard, run only its owning test file, then restore it from the commit. A guard that no test catches gets a test or is removed. A guard that only a browser/E2E test catches is missing its lower test.
- Run the verify finder in references/verify-skill.md first. It says whether a verify skill covers this change and which Noticed line to add. If one does, follow it for the UI or service check: it takes the lock, walks every AC, runs a short regression pass, and sorts failures.
- If the finder finds none, use today's steps: for a UI slice, open it in a browser at laptop and phone widths, walk every Given/When/Then scenario or acceptance criterion, check the console for errors, and capture screenshots of both as evidence. These walk screenshots are the PR evidence. Don't add screenshot steps to the automated suite for that. For a service, run it locally and exercise the happy path and the spec's error cases.
- When the spec names approved pictures, put each built screenshot beside its picture and compare them part by part before the review: control styles, edges, spacing, words, and the page scrolled to its end. Fix each difference. One the spec leaves open can stay if the PR lists it with a reason; any other is a spec change (§2). After a fix, rerun the check above and retake the screenshots. Give the reviewer both sets.
- A claude.ai artifact or other hosted page gets the same phone and laptop screenshots before its first publish, not after (in the Claude app, the artifact-emulator skill). Look at them before you publish.

## 4. Review
Run the repo's code review if it names one, otherwise `review-code` against the diff, passing the spec file as the spec (not the design doc). **The reviewer is always fresh-context** (a subagent or session that never saw the build); never review your own build inline. Fix approved blockers, then re-verify. Never CONTEST a rule written in the repo's CLAUDE.md or spec rules: follow it, or ASK.

For `Route: feature` specs, and builds run by `orchestrate-build`, the review is one round and replaces the usual triage with the user:
- Triage the findings yourself. Fix every valid blocker and every major the verifier reproduced, then re-verify. Don't re-run the reviewers.
- If a blocker is a security issue, or the fix would change the spec's scope, stop and show the user.
- Majors no verifier reproduced (marked `reasoned, not run`, or from a repo review with no verifier) go in the PR's Review notes. Drop nits.

## 5. Close out
- Set the spec to `Status: done` and update the index if there is one. Under its `Estimate:` line (or the header's last line if it has none), add `Measured: <time>, first to last build commit · <n> ACs · real run yes/no`, from commit times; `quick-spec` estimates new specs from these lines. This is separate from the tracker's actual time below.
- If `.agents/tracker.md` exists, set only the row's Status now (create the row if the spec has none). Its PR and actual time are filled by `roadmap`'s status reconcile from the merged PR, not by this skill.
- Write the PR body:
  - **Summary**: the smallest description or diagram that makes the change clear
  - **Spec**: link, plus a table of AC IDs and the tests that cover each
  - **Evidence**: test output, screenshots, or a log of the real run. With a verify skill: the redacted summary.md table, and the line Screenshots are in .verify-evidence/ on the laptop and are not committed.
  - **Risk**: one-way door or two-way door, the blast radius, and how to roll back
  - **Review notes** (`Route: feature` and `orchestrate-build` builds): majors marked `reasoned, not run`, and any spec corrections made during the build
  - **Noticed, not touching**: the list from §1, or `None`
  - **Steps**: a table of step | estimate | actual | why it differed (agent time). Above it, one line: `Spec estimate <time> · actual <time> (first to last build commit, from commit times)`, using the spec's `Estimate:` line, or `no estimate in the spec` if it has none
- Commit everything the build changed (spec, index, review log, evidence) before calling `open-pr`, so the tree is clean. Then open the PR with `open-pr`, using the body above in place of its default body. It pushes, opens and merges only through its gate. The §4 review stands in for its review only if it found no blocker or major and nothing but the spec, index, review log and evidence changed after it; otherwise `open-pr` runs its one fresh review. Any major left in Review notes means the PR waits for the owner. A builder run by `orchestrate-build` commits, then follows that skill's push instruction instead of running `open-pr`.

## 6. Hand back
Write the hand-back note (`fox` section 1, `lens: engineering`) and run `sign-off` with it. Sign-off shows the summary and asks which of Fox's next steps to take. Don't name the next skill yourself. In `hint:`, say whether the PR is merged or waiting, and how many approved specs are left. When this skill ran as a step inside another skill, skip this: the outer skill hands back. A builder run by `orchestrate-build` skips it too: its report goes to the build manager.

## Tell Glue (last step, every time)
When this skill finishes, before the final reply, run `add-to-glue` so Glue shows what happened. Don't ask first and don't skip it: a finished skill that Glue hasn't heard about counts as unfinished. If Glue can't be reached, say so in one line and carry on.

- At the gate (with a board set): read the spec's ticket key, `Glue ticket: <id>` or the older form below (or `glue:<id>` in an existing PR for the spec), and move that ticket to `in_progress` (an old status reads as add-to-glue's section 3 says). If the spec has none of these, create a ticket in the repo's project and write `Glue ticket: <id>` on the spec.
  - `Glue quest: <id>` (the old form; read it, never write it)
- In the PR body (with a board set): include `glue:<id>`.
- When the PR opens: **PR opened** event. If the `Noticed, not touching` list isn't empty, also send a **Note** event with the text `Noticed during <spec>: <n> items` and the PR link. Send nothing when it's empty. Noticed lines that start with "No verify skill" are not counted, and a Note is sent only when the counted items number 1 or more. A builder that stops before the PR opens puts the count in its report instead. When it merges: **PR merged** event (ticket to `ready_to_release`; it becomes `done` after a successful deploy).
- **No board:** follow `add-to-glue`'s board rule. Under `board: none`, create, move and key nothing: no ticket, no `Glue ticket:` or `glue:<id>` line (existing lines stay). `add-to-glue` writes the event to `inbox.md` instead. With the profile missing, ask which profile applies, or unattended write nothing and report `Glue not updated: no profile`.