---
name: "orchestrate-build"
description: "Run a repo's spec queue as a build manager: triage drafts and ready specs, plan parallel waves by priority and dependencies, run builder agents, debrief each spec and update Glue."
---

# Orchestrate Build

This session is the manager, not a builder. It reads the spec queue, decides what gets worked on and in what order, runs builder agents in parallel where it is safe, and closes each spec with a Glue update and a short debrief. It writes no product code itself.

**First, read Fox's engineering playbook** (`../fox/references/playbook-engineering.md`) and apply the entries that fit this stage.

Start it in a fresh session on the repo, e.g. "orchestrate the build for <repo>". Optional inputs: a priority list, a max number of parallel builders, specs to skip.

## 0. Set up the run
1. Say in your first reply which repo this run is for, and the Claude project and Glue epics if you know them (otherwise say so), so a run started in the wrong place is caught at once.
2. Fetch the latest main. Main's spec folder is the queue; ignore specs that only exist on branches (list them for the user to land or drop).
3. Read the spec index(es), `.agents/tracker.md` and its mirror if they exist, and `docs/builds/` for an unfinished run. If a run file from an earlier session has open items, resume it instead of starting over.
4. Ask once, in one question round (with your recommendation for each):
   - Max parallel builders (recommend 1 per machine for local builds: two at once cause false test timeouts; more in the cloud)
   - Will they be away during the run? Local or cloud builds (recommend local while they're around). Whenever the user later says they're leaving, shutting down or going out, offer at once to move the remaining builds to the cloud. Cloud sessions don't report back, so check their PRs.
   - Effort: read `build_effort` from the queue's specs and compare the highest with this session's effort. If this session's is lower, ask the user to raise it before the first build. If you can't tell this session's, state the highest and ask them to check. Skip this if no spec names one
   - Whether builders may push branches and open PRs without asking each time (merging always stays with the user)
   - Any priority order that overrides the tracker
   - Each PR an earlier run held: what the hold protects against, whether a failure is safe (fails closed, such as an upload that is refused) or not, and merge now, merge behind a flag, or keep holding. Ask this every run; never hold it again in silence. A spec's `needs_owner_before:` line (write-spec) names the owner's step and whether a failure is safe
   - Cloud builds: before the first builder, check that `.claude/settings.json` on main allows `git push` for `feat/*` and `fix/*`. If it does not, tell the user that each builder will need a push approval in its own chat, and recommend they stay at hand or build locally.
5. Create the run file `docs/builds/<YYYY-MM-DD>-run.md` (local until close-out). It holds the plan, wave status, and a log line per event, so a later session can pick it up.
6. Create the status update beside it, `docs/builds/<YYYY-MM-DD>-status-update.md`, and keep it as the next section says.

## Status update: the record that survives a shortened chat
A long run fills the context window, the chat gets summarised, and detail is lost. The status update keeps it for the retro. The run file holds times and results; this file holds what was decided and found.

- **What goes in it:**
  - Where things stand, with the time, rewritten at each update
  - What the user asked for and decided, in their own words, with the time and what it changed
  - Questions asked, when they were answered, and the work that waited
  - Decisions you made, why, and whether the user was told
  - Every review: counts, each finding in one line, and whether it was fixed, left or passed to the user
  - Problems in how the run went, your own slips included
  - What is open for the user, and ideas for the retro
- **When:** after every event, in the same step as the run file's log line: a user message, a hand-back, a review, a merge. Don't wait for the window to fill, because you can't count on a warning. If you do see it filling up, bring the file up to date before anything else.
- **After a summary:** read this file and the run file before the next step. If something is missing and the full transcript is on disk, fill the gap from it. Otherwise write "not known". Never fill a gap from memory.
- **Save it off the machine:** in the cloud, commit and push both files to this session's own branch at each merge and before every pause, because the container can be lost.
- No passwords, keys, or personal details about students or staff.

## 1. Triage every spec on main
Read each spec that isn't `done` and put it in one bucket:

| Bucket | Test | Action |
|---|---|---|
| **Build now** | approved/ready, every dependency `done` on main | Goes in the next wave |
| **Waiting** | approved/ready, a dependency not yet `done` | Queue behind it |
| **Needs improving** | approved/ready but would fail a readiness check: vague ACs, missing contracts, TBDs, over ~300 lines, depends on something undefined | Don't build. Propose fixes (see below) |
| **Needs writing** | `Status: draft` | Don't build. Say what's missing and whether it needs `write-spec` (from a design doc) or `quick-spec` |
| **In flight** | `in-progress` | Check for an open branch/PR; resume or flag it as stale |

For Needs improving, run `review-doc` (Readiness reviewer only) on those specs, in parallel with the first wave. Spec approval is always the user's call: present fixes, apply only what they approve, and land them on main the way `write-spec` step 5 does. Then the spec moves to Build now or Waiting.

## 2. Plan the waves
1. Priority order: the user's stated order, then the tracker's order, then the index's dependency order, then spec number.
2. Build the dependency graph from each spec's `depends on`. Flag cycles and missing dependencies as blockers.
3. Fill each wave in priority order, up to the max builders, skipping any spec that conflicts with one already in the wave:
   - Its "Files likely to change" overlap with another spec's
   - Both change the database schema or migrations
   - Both change the same contract (endpoint, event, shared type)
   Conflicting specs go in the next wave, so builds don't fight over merges.
4. A dependent spec can only start once its dependency's PR has merged to main (build-from-spec checks `done` on main). Show this as the critical path.
5. Show the user one short table: wave, spec, priority, depends on, why it's in this wave, estimate (from the tracker if there is one). Note the critical path and anything blocked. Get one OK, then start.
6. If two or more specs in a wave add `CHANGELOG.md` lines and main has no `## Unreleased` heading, first land one on main in a one-line docs PR. The builder prompt (§3) tells builders to add their lines under it.

## 3. Run builders
Before starting any spec that waited behind others, recheck its list of files (`Files likely to change`, or `Touches` in some repos) and the sizes and statuses it names against main. Anything out of date is a spec fix the user approves (§1). If they're away, park it and start the next unblocked spec.

For each spec in the wave, spawn one builder agent in the background with an isolated git worktree. In-process builders (subagents of this session) can't start a fresh-context reviewer of their own: pick the second review option in the prompt below, and when they report, start the reviewer yourself (a fresh subagent given the branch diff or PR, the spec, and the builder's screenshots with their approved pictures if there are any, never the builder's report). Send its findings back to the builder with SendMessage. Pass only:
- The spec's path on main and the repo
- This prompt:

> <The active profile's whole `## Glue` block, copied as-is.>
>
> Run the `build-from-spec` skill on `<spec path>`, on a fresh branch `feat/<NN>-<slug>` (or `fix/<NN>-<slug>` for a fix spec, with the spec file's 3-digit number, as `open-pr` names them) from the latest main. Don't merge: the build manager merges. You cannot ask the user questions. If you hit anything that build-from-spec says to stop and ask about, stop and return `BLOCKED` with the exact question and your recommended answer. <Push and open the PR when done | Stop before pushing and return `READY_FOR_PR`>. Add `CHANGELOG.md` lines under the existing `## Unreleased` heading (create it where the repo puts it only if main has none); never create a second one. Before finishing, add a `## Findings` section at the end of the spec in your branch: what was unclear or wrong in the spec, surprises in the code (out-of-scope bugs and smells go in the PR's `Noticed, not touching` list instead), decisions you made that the spec left open, and anything the next builder should know. Return a report: status (DONE / READY_FOR_PR / BLOCKED / FAILED), branch, PR link, commits, ACs covered and by which tests, spec changes made, `Noticed, not touching` count, review findings (MISREAD / FIX / CONTEST / ASK counts), the paths of the screenshots and the approved pictures they were compared with, time from first to last commit, and anything you're unsure of. Estimate each step up front, start every recap with `Step N of M: <step>, est <time>`, and end the report with a table: step | estimate | actual | why it differed. <Review with a fresh-context reviewer, never your own | Skip build-from-spec's review step: return after verify; the build manager sends a fresh reviewer's findings with SendMessage, and you triage and fix them as build-from-spec's review step says>. Never CONTEST a CLAUDE.md rule: follow it or ask. Fix every valid blocker and every major the verifier reproduced, or put `OPEN BLOCKER` and your reason at the top of the report. Majors no verifier reproduced go in the PR's Review notes. Verify for real uses the repo's verify skill when one covers the change (build-from-spec §3). If the verify lock times out, or the recipe needs a cheap-green change, return BLOCKED with the reason. If the push is refused, retry once, then report `PUSH REFUSED` at once and wait.

Start each builder on the model and effort the spec's `build_model` / `build_effort` fields name; if they're missing, use the session default.

Before any call that may need an approval, such as raising a builder's effort, say in chat that an approval may appear. Answer waiting builders and start the others first. If the user is away, skip the call, log it in the run file and start that builder at the effort you can.

Don't pass conversation history or your view of the spec: the build should depend on the spec alone.

While builders run:
- Don't poll. React when a builder reports back.
- Ask the user in plain text, not only in a dialog.
- `PUSH REFUSED`: tell the user at once, with a link to that builder's chat.
- `BLOCKED`: if the question is a small detail the spec left open, answer it and continue that builder with SendMessage. If it changes behaviour or scope, take it to the user, with the builder's recommendation. A BLOCKED naming the verify lock needs no answer: move on to the next spec and retry this one when the lock is free.
- `READY_FOR_PR`: batch these and ask the user once for the set.
- `FAILED`: read the report, decide retry (once), send back to `quick-spec`/`write-spec`, or park. Say which.
- When a builder's slot frees up, start the next unblocked spec from the plan; don't wait for the whole wave.
- When a PR is open and green, ask the user to merge it (or merge it if they say so). Merging is what unblocks dependents.
- When main moves, check `git diff --name-only` before sending a builder back to rerun: docs-only moves don't need one, unless the repo's tests read those docs.
- Don't land your own process or tooling PRs while builders are in their test phase; each one forces reruns.
- When you merge main into a builder branch yourself (to fix conflicts), rerun the whole test suite, not only the changed-tests check, even if main's move was docs-only. A line that a clean merge duplicates passes the conflict check but can fail a test.

Keep the user's view short: one line per event (started, blocked, PR ready, merged), and the task list ticked as specs finish.

## 4. Close each spec (every time a spec's PR merges)
1. **Glue**: run `add-to-glue` for the PR merged event (and PR opened, if not already told). If the builder's report has a `Noticed, not touching` count above 0 and no Note was sent, send build-from-spec's Noticed Note. Don't skip it.
2. **Debrief**: write `docs/builds/debriefs/<NN>-<slug>.md`, about 5 minutes of work, from evidence rather than impressions. Read the builder's report, the PR diff and description, the review log lines, and the spec's Findings section.
   - Outcome: done / done with changes / parked, and the PR link
   - Estimate vs actual time, and builder rounds (retries, SendMessage continuations)
   - Usage: the builder's total tokens and run time, copied from the notice its agent sends when it finishes (and from each continuation), summed per spec. Write `not reported` when the notice has none. Never estimate it.
   - Spec quality: changes made mid-build, questions raised, ACs that were untestable or missing. This is the best signal of how well the spec stage worked.
   - What the agents did: steps that helped, steps that were wasted, anything done that wasn't asked for, review findings that were worth having vs noise
   - Usefulness: 1–5, with one sentence on why
   - Improvement candidates: each one line, tagged with the skill or file it would change (e.g. `[write-spec] require error codes in Contracts`, `[orchestrate-build] stagger schema specs`)
3. **Archive the builder's chat**, only once all four are true: the PR is merged to main, the spec's Findings section is on main with it, the debrief is written, and Glue has the merge event (under `board: none`, the `PR merged` line in `<folder>/inbox.md` counts). If any is missing, leave the chat open and say which one is missing.
   - If this session has a tool that can archive or close a chat or session, use it on that spec's builder chat. Archive only the builder chat for this spec, never the orchestrator's own chat or another spec's.
   - If there's no such tool, or it fails, post one line: "Safe to archive: <spec> builder chat" with a direct link to that chat, so the user can archive it.
   - Log it in the run file: archived, or handed to the user.
4. If the spec changed behaviour, copy or a design, run `design-sync` so designs, guides and the design register match what shipped.
5. Add a line to the run file and replan if a merge unblocked something.

## 5. Close out the run
When the queue is empty, blocked, or the user stops:
1. Finish the run file: what was built, PRs, what's blocked and on what, what still needs writing or improving, and which builder chats were archived or are still open (with the reason, e.g. PR not merged yet).
2. Add an **Improvement plan**: group the debriefs' improvement candidates by skill, count how often each came up, and list the top 3–5 with the evidence. This is input for `retro`; don't edit skills here.
3. Bring the status update up to date, then land `docs/builds/` (run file, status update and debriefs) on main in one docs-only PR, the way `write-spec` lands docs.
4. If `.agents/tracker.md` exists, run `roadmap` status mode so the tracker matches main.
5. When the whole queue is finished, run `retro` on the round. It reads the status update, and deletes it in its own PR. If the run only stopped or is blocked, skip this and keep the file for the next session.
6. Hand back. Write the hand-back note (`fox` section 1, `lens: engineering`) and run `sign-off` with it. Sign-off shows the summary and asks which of Fox's next steps to take. Don't name the next skill yourself. In `hint:`, say whether a round has shipped and how many drafts still need writing. When this skill ran as a step inside another skill, skip this: the outer skill hands back.

## Tell Glue (last step, every time)
When this skill finishes, before the final reply, run `add-to-glue` so Glue shows what happened. A finished run that Glue hasn't heard about counts as unfinished. If Glue can't be reached, say so in one line and carry on. Follow `add-to-glue`'s board rule: under `board: none` it writes to `inbox.md`, and with the profile missing it asks which profile applies.
- Every spec closed in this run has had its PR events applied.
- Add a **Note** to each epic the run touched, with the run file's path and the top improvement candidate.

## Rules
- Never build from a draft, a design doc or the conversation; that's build-from-spec's gate and the orchestrator doesn't bypass it.
- Never approve a spec or merge a PR without the user.
- Never run two builders on conflicting specs.
- Never archive a builder chat before its PR has merged and its learnings (Findings, debrief, Glue) are saved: the chat is the only record until then.
- If more than one builder fails for the same reason, stop starting new builds and show the user: it's probably a spec or setup problem, not a builder problem.