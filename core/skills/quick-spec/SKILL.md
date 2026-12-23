---
name: "quick-spec"
description: "Write a one-page spec for a small, reversible change that fits in one slice, ready to build from. Use instead of plan and write-spec for adjustments and small features."
---

# Quick Spec

The short route from idea to ship. Code is still built only from an approved spec, but the spec is one page and there is no design doc, doc review or schedule.

**First, read Fox's engineering playbook** (`../fox/references/playbook-engineering.md`) and apply the entries that fit this stage.

Aim for about 10 minutes and one approval from the user.

## 1. Pick the route
Read the request and the code near the change, then choose:

- **Quick:** a bug or tweak with no new behaviour decision. Don't write a spec. Fix it, test it and open a PR.
- **Feature:** this skill. All of these must be true:
  - It fits one slice, about 2 days or less
  - It is easy to reverse
  - It follows existing patterns and flows
- **Project:** anything else. Stop, say it is too big for this skill, and hand back (step 5) with that as the `hint:`.

These always go to Project, however small the change:
- Payments or money movement
- Auth or permissions
- New handling of personal data
- Destructive or hard-to-reverse migrations
- Public APIs, events or other contracts that outside consumers rely on
- A new kind of user flow with no existing pattern to follow

Say which route you chose and why in one line. The user can overrule it.

## 2. Resolve the unknowns
Read the code before asking, so you don't ask what you can see. If you are in a chat without the repo, attach it first. If the prompt is short, or anything about behaviour, wording or scope is open, ask before writing: a round of up to 4 questions with the multiple-choice question tool when available, each with your recommended answer first so the user can just say yes. Ask a second round only if the answers open something new. Don't fill gaps with guesses, and don't leave assumptions for later: anything you'd have to assume becomes a question now, and the spec records the answer. A spec with an unanswered assumption can't be approved. Before writing, check for ready or in-flight specs that touch the same screens or files, and for existing tests that guard copy or behaviour you're changing. Skip questions only when the prompt already settles everything. If the change reads an outside file or feed, ask for one real sample of each format in this round, and name it in Tests.

If the change has a visible UI decision, run `quick-design` first, save the chosen PNG in the repo's designs folder, and link it.

If you still can't make the behaviour exact after that round, it isn't a Feature. Say so and stop as a Project (step 5).

## 3. Write the spec
Use the repo's spec folder and numbering, taking the next free number from the latest main (fetch it first). Otherwise write `specs/<slug>/001-<slug>.md`. If the spec folder's README sets its own rule for how specs reach main, follow it.

1. Header: `Status: draft`, `Route: feature`, `Estimate: <agent time, first to last build commit> (estimate, <basis>)`. Set it after the acceptance criteria and files are written, from what this spec asks for, never from a default range:
   - **Past builds first.** Read the `Measured:` lines of the specs in the repo's spec folder (`grep -r "^Measured:"`). Pick the two or three closest to this spec: similar work, judged from their titles, a similar AC count, and a real run or not. Use the middle of their times. The basis names them, for example `like 030 (5 min) and 027 (4 min)`.
   - **Sizing when there are none.** If fewer than two specs have a `Measured:` line, or none is close: 10 min for up to 10 ACs, plus 2 min per AC over 10, plus 5 min if the build has to run something outside the repo's test scripts (a browser, a running service, the laptop). The basis says `sized: <n> ACs, real run yes/no`.
2. Scope: what this delivers, in one or two sentences
3. Out of scope: what it deliberately doesn't do
4. Design: link to the chosen PNG, if there is one
5. Acceptance criteria: numbered `AC-<NN>.<n>`, each binary and testable, including the error and empty cases that matter
6. Tests: each mapped to one or more AC IDs, naming the seam it tests through. At most one test per AC (money, the ledger, sign-in and permissions get every rule); no tests for copy, CSS or layout; no E2E unless an AC needs a real browser
7. Contracts: exact fields, endpoints or schema changes, only if any change
8. Files likely to change
9. Docs and guides to update: design files, user guides, runbooks, help pages and website copy this changes, each with the line to change, or "None"
10. For every new UI element, its default state (open or closed, empty, error)

Rules:
- No scope-guard ACs (repo files outside this change are untouched versus main). Tests that a run leaves its own fixtures unchanged are fine. They become tests that fail on every later branch. Put the limits in Out of scope; the build checks them in the PR diff.
- Keep it to one page. If it needs more, it is probably not a Feature.
- Aim for 8 acceptance criteria or fewer.
- No "etc.", "should probably", "handle errors appropriately" or TBD.
- Use `GLOSSARY.md` terms when the repo has one, but don't add ADRs or new glossary entries.

## 4. Approve and land on main
Show the user the scope, out of scope and acceptance criteria. If the spec moves behaviour from one skill to another, name the move on its own line, even when the user approved the batch up front. Ask through `sign-off`, with the hand-back note from step 5, so approval and the next step are one question. One yes approves the spec and approves landing it on main.

Then, before any code:
1. Fetch main and branch `docs/spec-<NN>-ready` from it. If another PR took the number, renumber.
2. Set `Status: approved` (or the repo's `ready`) and add its index row.
3. Commit only the spec, its PNG and the index. Push, open a docs-only PR, merge it and delete the branch.

If the user stops before approving, still land the draft on main with `Status: draft` so it isn't lost.

The spec is approved only once main says so.

## 5. Track and hand back
Once the approval is on main, and if `.agents/tracker.md` exists, create one Notion ticket with Name, Status, Owner and Spec (the spec's path on main), following the token rules in `roadmap`. Skip estimates, dates and milestones.

Write the hand-back note (`fox` section 1, `lens: engineering`) for the `sign-off` in step 4, which asks which of Fox's next steps to take. It runs once: don't run it again here. Don't name the next skill yourself. In `hint:`, say that a build of this spec can run in this session, on a fresh branch from main. Start the picked step only once the approval is on main. When this skill ran as a step inside another skill, skip this: the outer skill hands back.

**Stopped as a Project** (step 1 or 2): there is no spec, so nothing is approved or ticketed. Run `sign-off` with a note that has `outputs: none` and only `too big for quick-spec: <why>` as the hint. It asks "Next:" and sets no status, and Glue gets a **Note** with the `Next:` text instead of a finished stage.

## Tell Glue (last step, every time)
When this skill finishes, before the final reply, run `add-to-glue` so Glue shows what happened. Don't ask first and don't skip it: a finished skill that Glue hasn't heard about counts as unfinished. If Glue can't be reached, say so in one line and carry on.

- When the draft lands on main (with a board set): create or link one ticket for the spec, state `todo`, and write `Glue ticket: <id>` on the spec's first lines.
- When the approval lands on main (with a board set): the ticket stays `todo` and gets `readyFor: build`, with the spec's path on main in its `docs`. Do this before starting the picked step.
- **No board:** follow `add-to-glue`'s board rule. Under `board: none`, create, move and key nothing: no ticket, no `Glue ticket:` or `glue:<id>` line (existing lines stay). `add-to-glue` writes the event to `inbox.md` instead. With the profile missing, ask which profile applies, or unattended write nothing and report `Glue not updated: no profile`.