---
name: "retro"
description: "After a round of work ships, compare plan vs reality (estimates, reviews, escaped bugs, design quality, real use) and turn the gaps into concrete edits to the skills, checks and steering files. Use at the end of each round."
---

# Retro

Closes the loop. Each round should make the next one go better, by changing the skills themselves rather than just noting lessons. Run it after every round, not only after a big launch, and aim for about 20 minutes. A retro covering one round is far cheaper than one covering everything.

**First, read Fox's engineering playbook** (`../fox/references/playbook-engineering.md`) and apply the entries that fit this stage.

## 1. Gather evidence (read, don't ask yet)
- `docs/reviews/` for this round, plus `docs/reviews/code-review-log.md` if it exists
- The ticket mirror named in `.agents/tracker.md`: estimated vs actual
- The git history and PRs: rework commits, spec departures, reverted changes
- Bugs found after merge and what stage should have caught them
- Which skills ran and which were skipped
- Whether real people have used this yet
- Lost work. Fetch all remote branches and main, then list:
  - Files under `docs/specs/`, `docs/designs/`, `docs/adr/` or `docs/reviews/` on a branch but not on main
  - Specs whose build PR merged but aren't `done` on main, and index rows that disagree with their spec file
  - Duplicate spec numbers, and specs renumbered during the round
  - Merged branches that were never deleted
  - Run the repo's spec check script if it has one (such as `npm run specs:check`)
- Repeated learnings: read `learnings.md` in the Glue folder named by the active profile's `## Glue` (`folder:`). List each line with `count` of 2 or more and no `promoted:`. Then group every line with a `Wanted` (the part after `→`) and no `promoted:` into themes. A theme is lines of one skill whose `Wanted` differs but which share one topic you can name in 2 to 4 words (for example, Slack tone). Don't group by skill or kind alone. A line belongs to at most one theme; if unsure, leave it out. A theme with 3 or more lines counts as repeated, even when each line has a count of 1. A line in a theme is proposed through its theme, not on its own. If the folder can't be reached, the file is missing or nothing qualifies, say so in one line and carry on. With `notes: notion`, read the Learnings rows instead, as `add-to-glue`'s Notes rule says.

## 2. Ask the team
Read the chat history first (re-read earlier turns if it was compacted). Ask one question at a time, each starting from the evidence with your own guess, so the team only confirms or corrects:
1. **Thrown away:** here's what got designed or built and then dropped. Which should an earlier stage have caught, and which was fine to learn late?
2. **Repeated or corrected:** where did you have to correct me, or tell me something twice?
3. **Unused:** which docs or screens did you never open or rely on? (Records are kept either way; this is about where people look.)
4. **Lost track:** where did you lose sight of where something lived, or what was waiting on you?
5. **Too much for the deadline:** which stage or review would you cut or shrink next time?

Also check, without asking: every stage's docs are in both the repo (`docs/designs/<slug>-<stage>/`) and the Project, each with a current `status.md`; and each stage ran in its own chat.

Show the evidence with the questions, so the answers can correct it.

## 3. Find root causes
For each gap, find the earliest stage that could have caught it and why it didn't: missing question in an intake, missing research source, missing reviewer lens, spec not precise, test gap, estimate too optimistic, output left on a branch. If a skill was skipped, ask whether it was too long or not useful, and make it shorter or sharper.

## 4. Propose concrete changes
Most important first, at most 8, each one a specific edit:
- A question to add to a skill's intake, a research source, a reviewer lens or check, a spec rule, a test or lint rule, a CLAUDE.md or glossary line
- Reviewer lenses that rarely produce useful findings: tighten their prompt or drop them
- Skills that aren't being used: cut them down until they're worth running
- Estimation: report the new calibration factor from roadmap
- Lost work found in step 1: land it on main, drop it, or fix the status, as one docs PR the user approves

- Repeated learnings from step 1: one proposal per line or theme, in one line each: the rule, the skill file and section it goes in, and why (with the count, or for a theme its name and the number of lines). For a theme, write one rule that covers its lines, not one rule per line, and list its lines under it by short label. These don't count towards the 8.

Show the user the exact proposed edit for each skill file. Apply only what they approve. Skill edits go through the skill save card, not local files, except edits from learnings: those go in the retro PR from section 5.

Never edit a skill from learnings automatically. Apply a learning edit only after the user's explicit yes for that edit. When you apply it, add `| promoted: YYYY-MM-DD` to its learning line, or to every line of the theme (with `notes: notion`, set each row's `Promoted` and its body line, as `add-to-glue`'s Notes rule says). Without a yes, change neither the skill nor the line.

## 5. Record
Append a short summary to `docs/retros/<YYYY-MM-DD>-<round>.md`: what went well, gaps, root causes, and the changes applied. Land it on main in one PR, with any approved learning edits.

## 6. Hand back
Write the hand-back note (`fox` section 1, `lens: engineering`) and run `sign-off` with it. Sign-off shows the summary and asks which of Fox's next steps to take. Don't name the next skill yourself. In `hint:`, give the edits approved but not applied yet. When this skill ran as a step inside another skill, skip this: the outer skill hands back.

## Tell Glue (last step, every time)
When this skill finishes, before the final reply, run `add-to-glue` so Glue shows what happened. Don't ask first and don't skip it: a finished skill that Glue hasn't heard about counts as unfinished. If Glue can't be reached, say so in one line and carry on.

- Event: a **Note** on each epic the round covered, with the retro file's path and the changes applied. Tickets that shipped and deployed move to `done` (from `ready_to_release` only, as add-to-glue's deploy event says).