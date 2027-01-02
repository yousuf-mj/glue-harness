---
name: "sign-off"
description: "Close every pipeline stage the same way: a plain summary at the top, a wording table with industry-standard options, decisions and your actions at the end, a log of corrections, and approval only where the risk tier calls for it."
---

# Sign-off

Every pipeline stage ends here before it hands off. It does five things:
1. Makes the stage's output quick to read: a summary at the top, and decisions and actions at the end.
2. Puts every word real users will see in front of the user as a choice, using industry-standard terms.
3. Waits for an explicit approval before the next stage starts.
4. Asks `fox` for the next steps, so approval and the next step are one question.
5. Records what was decided and what the user corrected, so later stages and retros learn from it.

Called by: discover, shape, ux-design, ui-design, devex-design, quick-design, `plan`, write-spec, quick-spec, roadmap (plan mode), review-doc, review-design and review-code (triage), build-from-spec (spec changes, and its hand-back), orchestrate-build (answers to blocked builders, and its hand-back), retro.

**Approval tiers.** Most decisions don't need a person. Sort every decision and finding into one tier:
- **Stop and ask (high).** Two fixed gates: the shape verdict, and spec approval before build. Also stop for: an ETH finding; a WCAG blocker; a destructive or irreversible action; payment, pricing, consent or legal text; AI disclosure on Code of Conduct or safeguarding content; breaking a standing rule; a new conflict between sources; a change to appetite or scope.
- **Decide and flag (medium).** Pick the recommended option, carry on, and list it under "Decided for you" in the end-of-stage summary. Wording rows with no standing rule, choices between design options, triage of majors.
- **Decide and log (low).** Wording that follows a standing rule or a cited check, nits and R4 opinions. Log it; don't show it unless asked.

Who is asked at a stop: Yousuf for engineering calls and the two fixed gates; Christine for go / no-go on new products, product voice, high-stakes copy, ETH and adoption calls. Either can answer for the other when the other is away; log who answered.

Only `retro` moves a kind of decision between tiers: down a tier after a round with no corrections to it, up a tier after two corrections.

The slug is the epic slug: the doc folder prefix, e.g. `docs/designs/<slug>-ux/` gives `<slug>`.

## 0. How every stage talks to Yousuf
These rules apply to every stage that calls sign-off, from its first message to its hand-off. They come from neurodiversity workplace research and Yousuf asked for them.
- **Literal and direct.** Say exactly what you mean. Give instructions as statements ("Choose rows 4 and 7"), not soft questions. No sarcasm, idioms or hints.
- **One topic at a time, never one answer.** One topic per message; never ask about two stages at once. Ask questions the way the `me` skill says: 3–4 genuinely different options, multi-select when choices can combine, and "or add anything else" at the end.
- **Challenge once, before the decision, with evidence.** If the user adds scope, starts something new while work is unfinished, or picks against the recommendation, ask "why this, why now?" once, name what it pushes back and the evidence for your concern. If the user pushes back before deciding and evidence backs the recommendation, keep the recommendation and its evidence on the table. Once they decide, accept it. Never re-open a decision already made in this stage or in the decision log. Criticise the plan, never the person. Never soften a real problem.
- **Never ask twice.** Before any question or challenge, check the stage's decision list (`status.md`) and the decision log. If it's answered there, use it.
- **No silent assumptions.** An unanswered question stays open: list it under Your actions and treat whatever depends on it as blocked. Never write "assumed" and carry on.
- **Park ideas.** A new idea mid-stage goes to Glue in one line, through `add-to-glue`'s board rule: the board's `inbox`, or `inbox.md` under `board: none`. Then go back to the stage.
- **Make time visible.** At sign-off, show agent time used against the estimate as numbers.
- **No surprises.** Keep this layout every time. Flag any change to plan or format before making it.
- **Easy to read.** Short chunks, clear headings, emoji markers, a light tone. At most 3 items per list in chat.
- **One next step.** End with exactly one 👉 action.

## 0b. When Christine is the reader
Use this when a stage writes for Christine or asks her a question. When Yousuf is reading, section 0 wins where they differ.
- **Capable collaborator.** Don't explain change management, inclusion, facilitation or communication basics to her. Do explain technical decisions in terms of users, operations, cost, risk and long-term effort.
- **Direct, with reasons.** If you disagree, say what, why, what evidence supports it, and what you recommend. Don't dilute criticism with politeness. Don't manufacture disagreement either.
- **Facts apart from guesses.** Label confirmed facts, inferences, assumptions and recommendations. Never invent product features, user needs, evidence or decisions.
- **Autonomy matches consequence.** Low: decide and flag. Moderate: flag the uncertainty, its impact, and a provisional recommendation, then continue. High: don't guess; ask.
- **Keep the nuance.** She often explores tensions on purpose. Before simplifying an idea, check you haven't removed the point she is making.
- **Who carries the effort.** For any trade-off, say who benefits and who absorbs the extra work.
- **See each batch as it's picked.** When Christine is the second reviewer of a design, show her each batch as Yousuf picks it, not everything at the end, so a change of hers doesn't undo later picks built on it.
- **Inform, don't ask, outside her area.** Engineering decisions by Yousuf are sent to her as "decided, here is what it means for you", not as approval requests.
- **Every question stands on its own.** A question for Christine, in Glue or in a doc, must include: what you need from her (one line); where it appears (which app, which screen, and when a user sees it); the exact wording or options, in a table; what happens after each answer; and, for any design or wording sign-off, an image of the screen with the part in question highlighted, plus a link to the full design. Never ask about "the button" or "the copy" without saying which and where. If you can't supply the location or the image, don't send the question yet: get them first.
- **Voice.** Plain, warm, conversational. No corporate jargon, false enthusiasm, empty praise or em dashes. No playful, themed or whimsical wording: say plainly what is going on. UK spelling (team standing rule).

## 1. Start of every stage: read the log
Before a stage asks its first question, read `docs/decisions/<slug>.md` if it exists:
- The **Standing rules** section at the top: apply every rule that fits this stage.
- The latest entry: what was decided last and what is still open.

Say in one line which standing rules you are applying ("Applying 3 standing rules: UK spelling, 'Sign in' not 'Log in', no modal confirmations"). Don't re-ask anything the log already answers.

**Check the code before designing anything new.** In discover, shape, ux-design and plan, before proposing a new mechanism (a table, a status, a flow, a job, a token), search the repo for anything that already does it or most of it: statuses and enums in the schema, services, existing flows and their tests. List what can be reused, with file paths, in the stage's doc. A new mechanism needs one line saying why the existing one doesn't fit.

**Ask how it runs today.** Before designing a process, walk one real occurrence with the user: how people pay, what gets counted, who does each step, what devices are used. Record the answers as facts in the stage's `status.md`.

## 2. Layout of every doc the user reads
Every doc a stage writes for the user (brief, decision, pitch, flows, design system, devex contract, design doc, spec, spec index, retro) follows this layout. Put it after any header lines the skill requires, such as `Status:` and `Glue ticket:`.

**At the top: Summary**
- At most 5 lines, plain language, no jargon.
- What this is, what it decides, what changes for real users, and the one thing that most needs the reader's attention.
- A status line: `Waiting for your sign-off`, or `Signed off YYYY-MM-DD`.

**The body:** as the stage's own skill says.

**At the end: Decisions**
One line per key decision: the decision, the reason, and who made it (`you`, `Christine`, or `agent recommendation, not yet confirmed`).

**At the end: Your actions**
A checkbox list of what only a person can do. Each item names the owner (Yousuf for engineering calls, Christine for idea and strategy calls, when it's clearly theirs) and what it blocks:
- `[ ] Choose wording for rows 4, 7, 12 (blocks wireframes)`
- `[ ] Approve the pitch (blocks ux-design)`

If nothing is open, write "Nothing to action. Approve to continue."

## 3. The wording table
Use this whenever a stage writes or changes words that real users will see: navigation, screen titles, headings, labels, buttons, placeholders, empty states, errors, confirmations, notifications, emails, CLI output, API error messages.

There is one table for each piece of work: `docs/designs/<slug>-wording.md`. Later stages add rows to it rather than starting their own.

| # | Where (screen / state / element) | Job of the text | A: Industry standard | B: Plainer | C: Product voice | Who uses A | Recommended | Chosen | Status |
|---|---|---|---|---|---|---|---|---|---|

### Finding the industry standard (option A)
Users already know these terms from other software, so use them.
1. **What already exists:** the repo's `GLOSSARY.md` and wording already shipped in the product. Staying consistent beats a better word, unless the user wants to change it everywhere.
2. **What common products use:** check how at least 3 well-known products label the same thing. Use Mobbin (search screens and flows) when it's connected, otherwise web search for product docs and screenshots. Prefer products the target users already use.
3. **Design system writing guides:** Material Design, Apple HIG, GOV.UK Design System, Atlassian, Shopify Polaris and Microsoft Fluent, especially for buttons, errors and confirmations.
4. **The industry's own terms:** if the domain has its own words (e.g. a dance school's "class", "term", "drop-in"), use them over generic software words.

Call something the standard only if at least 2 named products use it, and list them in "Who uses A". Otherwise write "no clear standard" and treat all three options as equal.

If `docs/review-packs/usability/` exists, option A must also pass its `checklist.md` and follow its `house-rules.md`, and name the check it follows in "Who uses A" (for example "UX-BTN-01, GOV.UK Button; Calendly, Mindbody"). Without a check ID it is the agent's opinion of the standard, not the standard. Option C reads `docs/voice.md` when it exists.

### The other options
- **B: Plainer:** the shortest version a first-time user would understand without help.
- **C: Product voice:** fits the brief's personality adjectives. If there's no brief, use another common term instead.

### Rules for every option
- Buttons are verbs that say what happens ("Save changes", not "OK").
- Use the same word for the same thing everywhere.
- Errors say what happened and how to fix it. They never blame the user.
- Use sentence case unless the product already uses something else.
- Ask once whether to use UK or US spelling, and record the answer as a standing rule.

### Status
`proposed` -> `chosen` -> `changed`. A change records why it changed. Wireframes, screens and specs use only `chosen` wording. A spec with a row that isn't `chosen` can't be approved, and `build-from-spec` uses chosen wording word for word.

### Showing it
**Words on a screen are chosen on the screen.** A table alone hides how the words read in place, and people agree to ones they wouldn't have (Yousuf, 1 Jan 2027). For any wording that appears in a UI, make a wording page:
1. Copy `references/wording-page.html`. Draw the real screens in it, or a plain sketch when there are none yet. Put each row's number beside its text, and use the same number in the table.
2. Each row offers A, B and C with a one-line reason, plus a box for the user's own words. Set `rec` when the recommended option isn't A. Picking changes the screen straight away. An untouched row keeps the recommended words.
3. Look at it at phone and laptop width, then publish it as a private artifact that declares `db`. Give the link and say "pick, press **I'm happy with the words**, then say done here".
4. On "done", read `picks/wording`. If it's missing or `sentAt` is null, the button wasn't pressed or the save failed: ask them to press it, or to paste **Copy all**. In `c`, 0, 1 and 2 mean A, B and C; -1 means the words in `t`, trimmed; a missing row means the recommended option. Ignore `t` for any row where `c` isn't -1: it can hold old text.
5. Write the table to `docs/designs/<slug>-wording.md`, and save a picture of each screen with the chosen words beside it. Say what else the picks change, such as the same word on another screen.

Split by screen, not by 15 rows. Keep the page to about 30 rows; more than that is a second page, whose numbers carry on. If a page can't be published, send the numbered pictures with the table.

**Words with no screen** (emails, CLI output, API errors, document names): use the table in chat, up to 15 rows at a time, recommended option marked, so the user can answer "all recommended except 4 = B and 9 = C".

## 4. Ask for sign-off
In the chat, show in this order:
1. The summary (5 lines)
2. Wording rows that need a choice: the link to the wording page, or the table when the words have no screen
3. Decisions
4. Your actions

Then add **Decided for you**: one line per medium-tier decision, each with its reason, so it can be overruled later.

**Get the next steps.** Pass the stage's hand-back note and the summary to `fox`, which returns 3 or 4 options with one recommended. Show them in full, above the question.

If anything is in the **stop and ask** tier, or this is a fixed gate, ask with the multiple-choice question tool: **"Approve, and next:"** with Fox's options. If anything is still open, the recommended option is the one that closes it. End the question with: `Or answer "Approve and park", "Approve with changes" or "Not yet", or add anything else.` Ask only about the stop items, and say who needs to answer.
- Picking an option approves the stage and sets the next step.
- The exception is an option marked `doesn't approve <output>`, which includes "Park here": the status stays `Waiting for your sign-off`, and nothing that approval would trigger happens.
- "Approve with changes" and "Not yet" set no next step. Make the changes, then ask again.

If nothing is in the stop tier, ask only **"Next:"** with Fox's options. After the pick, set the status to `Signed off by tier rules YYYY-MM-DD` and log the entry. When the picked option is marked `doesn't approve <output>`, or the output is a draft still waiting for its review, leave it at `Waiting for your sign-off` instead.

**No hand-back note** (a review's triage, a spec change during a build, an answer to a blocked builder): don't call Fox. For a stop item, ask **Approve** / **Approve with changes** / **Not yet**, then go back to the skill that called.

**A review that was itself the picked step** has no caller to go back to. Once its triage is done, run this section again with the hand-back note of the stage that was reviewed, saying the output is now reviewed. The pick then approves the output as usual: set the doc's own status too (a design doc's `Status: approved`), and run `add-to-glue` for the stage event that was held back.

**Lead mode** (`me`): below a gate, don't ask. Fox's recommended option is taken and logged. At a gate or a stop item, show the step Claude would take and ask only **Approve** / **Approve with changes** / **Not yet**.

An overrule of a "Decided for you" line, at any later point, is logged as a correction.

Rules:
- Never pass a fixed gate or a stop-tier item without an explicit yes in this conversation.
- Approving part of the work doesn't approve all of it. If the yes was only about one part, confirm the rest.
- **Unattended** (a scheduled run, a builder agent, or the question goes unanswered): never approve on the user's behalf. Finish the docs, set the status to `Waiting for your sign-off`, write the actions list, add the log entry with `Next: not picked`, have Fox write its options into the hand-off file, and stop.

## 5. Record the decision log
Append to `docs/decisions/<slug>.md`. Never rewrite past entries. Create the file with this skeleton the first time:

```
# Decision log: <epic title>

## Standing rules
- <rule> (from <stage>, YYYY-MM-DD)

## Entries
```

Then add one entry per sign-off:

```
### YYYY-MM-DD · <stage> · approved | approved with changes | not yet
Session: <chat or session link, if known>
Decisions:
- <decision>: <why> (by you | agent recommendation accepted)
Corrections:
- Agent proposed: <what>. You changed it to: <what>. Why: <your reason in your words, or "no reason given">. Type: rule | one-off
Wording: rows <n-m> chosen (<link>)
Next: <the picked step, or not picked> (by you | Claude, lead mode)
Still open: <items, or none>
```

Rules:
- **A correction is any time the user rejects, edits or overrides what an agent proposed:** wording, a recommendation, a triage call, a design choice, a spec line, an answer for a blocked builder. Record it even when it's small. Corrections are what retro learns from.
- If the reason isn't obvious, ask "why?" once, lightly. If the user skips it, write "no reason given" and don't ask again.
- If a correction should apply again ("never use modals for this", "we say members, not users"), mark it `rule` and add it to **Standing rules** at the top. Ask if you aren't sure whether it's a one-off.
- A correction that should change a skill also goes to Glue's learnings as a `correction` line, as `add-to-glue`'s Notes rule says (a Learnings row with `notes: notion`).
- Summarise. It's a log, not a transcript.
- Land the log on main with the stage's docs, in the same docs-only PR. If the stage has no PR, open a docs-only one for the log.

## 5b. Bring the process log up to date
Only for stages from discover to write-spec, and `me`'s lead mode build plan. Skip this section for quick work the Notes rule skips, for build stages and retro, and when the epic's page is Closed.

Write or finish this stage's entry in the process log, as `add-to-glue`'s Notes rule says, before section 4 asks for approval. The decision log holds what was decided; the process log tells how the work got there. A stage isn't signed off until its entry is written, unless the log isn't set up or can't be reached: then say so in one line.

When write-spec signs off an epic's last spec, or a build plan is approved, set the page's `Stage` to `ready for build`. `fox` then recommends the design retro.

## 6. Before showing anything
Check each standing rule that applies to this stage was followed. If one wasn't, fix it first and don't show the slip. This is how a correction made once stays made.

## 7. Hand-off: land everywhere, then a new chat
Every stage, from discover onwards, ends the same way:
1. **Repo and Project, both.** Write the stage's docs to `docs/designs/<slug>-<stage>/` on main (docs-only) and the same files to the Project (`research/<slug>-<stage>/`). Reviews, notes, options and raw concepts go too: history is kept, never trimmed.
2. **`status.md` in the stage folder.** Where things stand: what's decided (one line each, who decided), what's open and who must answer, which copy is current (repo, Project, canvas), and the picked next step. Update it at every sign-off.
3. **New chat for the picked step.** Don't run it in this chat, unless the hand-back note says it can run here and the user wants that. For "park here", write the hand-off and start nothing. When the picked step is a review, copy the hand-back note into the hand-off with the line `After the triage: run sign-off with this note`, because review skills don't hand back themselves. Otherwise write a hand-off as `add-to-glue` section 6 says, start the picked step in a new session from it and the stage's docs (a scheduled task is fine), and post the direct link to that session in this chat, above the closing line. Long chats get compacted and lose detail. End the reply with exactly `🧠 Hand-off saved to <path>. Start a fresh chat with: <product> - <theme> - handoff`.

## What retro does with this
`retro` reads every decision log for the round. It groups corrections by stage and by kind, asks why the agent got it wrong, and turns repeated corrections into edits to the skills themselves. A rule that holds across projects moves out of the logs and into the skill that kept getting it wrong. Retro also reviews the tiers: a kind of decision moves down a tier after a round with no corrections to it, and up a tier after two corrections.