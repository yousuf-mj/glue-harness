# Changelog

## 0.1.0 (2026-11-25)
- All 19 skills copied in as-is; waves tracked in docs/skill-status.md
- Work profile, me.md, Glue template, session-start update hook

## 0.1.1 (2026-11-25)
- me.md and profile.md become skills (me, profile-work) so the Claude app gets them too

## 0.1.2 (2026-11-25)
- /update-harness command for a manual update

## 0.1.3 (2026-11-25)
- New writing skill with references

## 0.1.4 (2026-11-25)
- New journal skill: one-line daily log in Glue `journal/YYYY-MM-DD.md`, evening wrap with summary and open loops

## 0.1.5 (2026-11-25)
- Glue is no longer called "the quest journal", so "journal" only means the journal skill. add-to-quest now responds to "update Glue"

## 0.1.6 (2026-11-25)
- Telemetry hooks log request and tool timings to Glue `telemetry/YYYY-MM-DD.jsonl` (Claude Code only; no-op when ~/glue is missing)
- Journal evening wrap adds a `## Speed` review and a Speed line in the summary

## 0.1.7 (2026-11-25)
- New people skill: one private profile per person in Glue `resources/people/`, from a template, with a data rule (write as if they'll read it; no health, private life or personality guesses)
- Journal feeds `meet` lines into matching profiles and lists meetings with no profile at the evening wrap

## 0.1.8 (2026-11-26)
- Claude app requests are timed: `mark.py` writes `prompt`/`stop` telemetry lines (session `cowork`), a lower bound from first to last tool call
- Speed report flags app requests, shows no tool/model split for them, and ends a missing `stop` at the last event instead of the next prompt

## 0.1.9 (2026-11-26)
- Writing skill 0.2.0: voice and tone. Voice (who is speaking) stays the same; tone (casual, neutral, formal) changes with the doc type and reader
- New `voice/yousuf.md` from a voice interview, and `tone/casual.md`, `tone/neutral.md`, `tone/formal.md`
- Edits to drafts written in my voice are offered as new voice-file lines
- harness-work 0.1.4: in the Claude app, ask once for access to `~/glue` when it isn't connected, instead of skipping recording silently

## 0.1.10 (2026-11-26)
- People skill: after a meeting, finds the invite in the calendar (last 14 days) when a calendar tool is available. Date, length and organiser go in the Log line; full name, title, team and other work facts are offered in one list and added only when approved. No ratings or praise are copied (spec 003)

## 0.1.11 (2026-11-27)
- Profiles name their mail and calendar tools in a `## Connectors` section (format in README "Profiles"). Core skills never name a provider; a missing connector gives `📅 Calendar not connected` or `✉️ Mail not connected` (spec 004)
- Owl uses today's calendar: a `📅 Free:` line before the buckets, a budget capped at the next meeting minus 5, the next meeting on the time line, and "wrap up or park?" 10 minutes before it. It creates a focus block or a reminder only on an explicit yes, and stores only start, end and subject
- People and journal read `calendar.search` from `## Connectors`
- harness-work 0.1.5: `## Connectors` for Microsoft 365, working day 09:00–18:00

## core 0.1.12 (2026-11-30)
- Retro edits from 28 Nov (saved in the Claude app, now in the repo): sign-off checks the code and asks how it runs today, lands every stage in repo and Project with `status.md`, one chat per stage, listening rules; ux-design keeps to flows and wireframes; ui-design owns the one wording table and canvas comments; retro asks the five new questions
- Retro edits approved 29 Nov: orchestrate-build push pre-flight, `OPEN REQUIRED` and `PUSH REFUSED`, plain-text asks; write-spec wording rows for every string and local/cloud effort
- New personal profile, `harness-personal`: Glue on claude.ai, Gmail, Notion Calendar

## core 0.1.13 (2026-11-30)
- The rest of the 28 Nov retro edit #1: elephant-plan's reuse check and goldfish-review's Critic search the code for what already exists

## core 0.1.14, harness-personal 0.1.1, harness-work 0.1.6 (2026-11-30)
- Board address from the profile (spec 007): both profiles get a structured `## Glue` section (`board`, `board.url`, `folder`, `repos`, `missed-updates`, `missed-updates.url`); `type:`, `path:` and `## Core version` go
- `add-to-quest` holds the board rule: profile missing asks (or, unattended, writes nothing); `board: none` makes no board or Notion call and appends to `<folder>/inbox.md`; repo guard on `repos:`; Notion parking and catch-up only when `missed-updates` is set
- write-spec, quick-spec, build-from-spec, quick-design, design-sync and roadmap create, move and key nothing without a board; sign-off parks ideas through the board rule
- orchestrate-build passes the profile's `## Glue` block to builders and accepts the `inbox.md` merge line for archiving
- journal, people and me read `folder:`
- Update hook and `/update-harness` also update `harness-personal`
- New `scripts/check-names.sh` (with `scripts/test_check-names.sh`) checks `core/` for board, Notion and personal repo names
- One folder template for both profiles: titles drop "(work)", and it gains `owl/` and `backups/` (spec 009)
- Profile hooks say how to create a missing `~/glue/`, or that standing rules weren't loaded when the folder has no `standing-rules.md`; they never write to disk (spec 009)
- `docs/release/0.1.14.md`: the release checklist (spec 009)
- Owl reads the board, repos and Notion source from the profile's `## Glue` (spec 008). Under `board: none` it keeps focus and sweep records as files in `<folder>/owl/`, gathers from `inbox.md`, the journal and `owl/`, skips the board rows of the hand-off checklist, and sweeps stale `inbox.md` lines and `projects/` docs. Empty `repos:` gives `No repos set in the profile`
- `add-to-quest` hands off to owl under `board: none` again, now that owl supports it
- `bash scripts/check-names.sh` passes on `core/`

## core 0.1.15, harness-work 0.1.7 (2026-12-01)
- Notion backup for the work Glue folder (spec 014): under `board: none`, when the folder can't be reached and `missed-updates` is set, `add-to-quest` parks the `inbox.md` line in Notion; the next run that reaches the folder copies Waiting rows into `inbox.md`
- Work profile sets `missed-updates` to its private **Glue missed updates** database
- `add-to-quest` loads Notion tools by keyword, so parking works in the Claude app as well as Claude Code
- `scripts/check-names.sh` uses `grep --null` instead of `-Z`, which found nothing on macOS, and also flags the work database ID

## core 0.1.16 (2026-12-01)
- Question rule in `me`: one topic per message but never one answer. Offer 3–4 genuinely different options, use multi-select when choices can combine, and end with "or add anything else"
- discover, ux-design, ui-design, devex-design, sign-off and owl point to that rule instead of "recommend an option first"

## glue-core 0.2.0, glue-personal 0.2.0, glue-work 0.2.0 (release day)
- Core rename to Glue (spec 012). Plugins `harness-core`, `harness-personal` and `harness-work` become `glue-core`, `glue-personal` and `glue-work`; the marketplace becomes `glue`; `/update-harness` becomes `/update-glue`. Each machine switches by hand once (spec 013)
- `add-to-quest` becomes `add-to-glue` ("add to glue", "update Glue"); its `inbox.md` line ends `(from add-to-glue)`, and its Notion catch-up also accepts lines parked before the rename
- Every core skill uses projects, epics and tickets, and the statuses `backlog`, `todo`, `in_progress`, `ready_to_release`, `done` and `wont_do`. A spec approval sets `todo` with `readyFor: build`; only a merged PR sets `ready_to_release`
- write-spec, quick-spec and build-from-spec write `Glue ticket: <id>`; add-to-glue, build-from-spec and owl also read the old key form and `glue:<id>`
- Owl reads focus files with old or new id fields and writes only the new ones
- me, journal and people keep script copies in `~/glue/.glue/`, moving an old `~/glue/.harness/` once; `mark.py` and `telemetry_report.py` carry `glue-scripts-version`
- Profiles drop the vocabulary line; profile hooks name the glue-core plugin when the folder is missing
- `scripts/check-names.sh` adds a whole-word check for old game words in `core/` and `profiles/` (`--words` runs it alone)

## glue-core 0.2.1 (2026-12-04)
- writing 0.3.0 (spec 015): before drafting or reviewing, applies the 10 latest `writing` learnings that fit and names them in one 📚 line; a repeated correction bumps the existing line's `count` and `seen:` instead of adding a line
- retro proposes each learning with `count` 2 or more as a skill edit, applies it only after a yes, and marks the line `promoted:`
- Learning line gains optional `seen:` and `promoted:`; GLOSSARY Promotion includes skill edits

## glue-core 0.2.2 (2026-12-04)
- glue-core 0.2.2: republish so claude.ai chat picks up the people description fix; quote the writing skill description.

## glue-core 0.3.0 (2026-12-07)
- Review skill split in three and the Goldfish and Elephant names retired (spec 016). The old skill names are gone:
  - `goldfish-review` → `review-doc` (doc mode), `review-design` (stage and design modes) and `review-code` (code and bug modes)
  - `elephant-plan` → `plan`
- No review rule changes. Text all three review skills share sits in a `shared:review` block, and the reference packs text in a `shared:review-packs` block
- New `scripts/check-shared.py`, run by the pre-commit hook, fails when one copy of a shared block differs
- `scripts/check-names.sh` adds `goldfish` and `elephant` to its whole-word list
- GLOSSARY: "fresh reviewer", "lead agent" and the three review skills

## glue-core 0.3.1 (2026-12-07)
- review-code findings carry proof (spec 017): `command`, `output`, `expected` and `new` or `pre-existing`. A finding marked `reasoned, not run` is capped at major, and a pre-existing finding never blocks
- review-code checks for a clean checkout first (`DIRTY CHECKOUT`), and a fresh verifier reruns each command before triage
- review-code lenses: a quality-bar guard and Fowler's 12 smells in Standards, STRIDE and LLM checks in Security, and a new Performance lens that says `potential impact` without measured data
- All three review skills: severity is blocker, major or nit only; MISREAD triage class, checked first; the second model runs only on request, read-only with the prompt on stdin, and says `Second model not run: <reason>` when it fails; `Not ready:` line after the last round
- review-code loop stops after 2 rounds, like the other review skills
- orchestrate-build: builders fix every blocker and major finding, or report `OPEN BLOCKER`
- GLOSSARY: Triage and Severity entries

## glue-core 0.3.2 (2026-12-07)
- quick-spec: spec header gains `Estimate:`; build-from-spec's PR report shows spec estimate vs actual from commit times (retro 2026-12-07)
- writing: a first draft is layout only (promoted learning, seen twice)

## glue-core 0.3.4 (2026-12-07)
- add-to-glue: handover docs carry a `Delete when:` line and are deleted by the session that lands their work (new section 6; Reply is now section 7)

## glue-core 0.3.3 (2026-12-07)
- build-from-spec: no cheap green (never loosen a test, checker or threshold to pass; expected values from the spec), and a `Noticed, not touching` PR list with one Glue line (spec 018)
- build-from-spec and orchestrate-build: one majors rule. Fix reproduced majors; `reasoned, not run` majors go in Review notes (spec 018)

## token-meter 0.1.2 (2026-12-07)
- Estimate shows the cost to warm the cache ("~$X to warm up", a 5-minute cache write), not a cache read
- The switch is text inside the Keep warm button, so clicking the switch toggles too
- New "Cold in Xm" countdown from the app's cache expiry
- Keep warm times pings from the reported cache lifetime (1 hour on a subscription, 5 minutes on API credits), not a fixed 5 minutes

## glue-core 0.4.0, glue-personal 0.3.0 (2026-12-09)
- Spec 022: on the personal profile, standing rules, inbox, journal, learnings and people live in a private Notion page (`notes: notion` and five `notes.*` keys), so skills can write them from the phone
- add-to-glue: new Notes rule. Every Notion write is read back and answered with its link; when Notion is down the line parks on the board inbox and moves over on the next write
- journal, people, retro, writing, owl, sign-off and me point to the Notes rule; the work profile is unchanged
- The personal session-start hook prints only the profile; `check-names.sh` also catches the Notion notes IDs in `core/`

## glue-core 0.4.1 (2026-12-09)
- ui-design: new `standards.md` beside the skill with dated default numbers (targets, text, contrast, focus), rules with evidence and the sources to fetch; every rule carries a label (standard, convention, research, opinion)
- ui-design: new step 2b, a standards check before directions are drawn; rules cite their strength and WCAG level; real size defaults replace "sensible"; a build-or-borrow rule (hand-built, native, headless) per component; dark mode follows the device and sets `color-scheme`; the check catches outline main buttons, missing loading states and patterns the research is against; tokens default to the Design Tokens 2025.10 format
- review-design: the accessibility lens adds WCAG 2.2 focus-not-obscured and dragging, reads `standards.md`, and never blocks on AAA, conventions or opinions; quick-design keeps 44px targets and 16px inputs in rough concepts

## glue-core 0.4.2 (2026-12-09)
- Spec 023: new `open-pr` skill. It names the branch `<prefix>/<summary>` (`feat/`, `fix/`, `hotfix/`, `docs/`, `chore/`) from the request, starting with the spec number when there is one, pushes it and opens the PR to main. It never pushes to main and never merges
- orchestrate-build and build-from-spec name builder branches `feat/<NN>-<slug>` or `fix/<NN>-<slug>` in place of `build/<NN>-<slug>`

## glue-core 0.4.3 (2026-12-10)
- Spec 024: `open-pr` reviews every PR with one fresh-context reviewer. It merges only when the review has no blocker or major, the PR is small (at most 100 lines in 5 files; `docs/` at any size; never the Project list), the repo is in the profile, local checks passed and there are no conflicts. It leaves a PR comment with the result. Anything else waits for the owner, and the reply names the first gate that failed

## glue-core 0.4.4 (2026-12-10)
- build-from-spec opens its PR with `open-pr` in place of asking before the push; builders under orchestrate-build keep its push instruction

## glue-core 0.4.5 (2026-12-10)
- New make-verify skill: reads a web UI app's repo once and writes its verify skill (launch, doctor, drive, evidence, cleanup) plus a feature map, then lands it as a branch (spec 019)
- Three scripts: `check-verify-skill.py` (structure checker), `redact-evidence.py` (secret redaction) and `parse-origin.py` (origin host parser); a sample web app in `tests/fixtures/sample-web/` for tests

## glue-core 0.4.6 (2026-12-10)
- Spec 025: build-from-spec commits everything the build changed (spec, index, review log, evidence) before calling `open-pr`, so `open-pr` never stops to ask. It sets only the tracker row's Status; `roadmap`'s status reconcile fills PR and actual time from merged PRs

## glue-core 0.4.7 (2026-12-10)
- make-verify now handles HTTP services and APIs, and apps with both a web page and an API (spec 020). The generated skill drives a service with exact `curl` calls and saves each request and response as text evidence with the new `save-exchange.sh`; the checker enforces the extra structure

## glue-core 0.4.8 (2026-12-10)
- build-from-spec uses a repo's verify skill in Verify for real (spec 021): it finds the skills that cover the change with the new `check-verify-skill.py --match`, takes a per-app lock with the new `verify-lock.sh` so two builds on one machine never start the same app at once, walks every AC at laptop and phone widths, runs a short regression pass, sorts failures in a fixed order and puts the redacted summary table in the PR. The detail is in `build-from-spec/references/verify-skill.md`. A repo with no matching skill builds as before, plus a Noticed line suggesting `make-verify`
- orchestrate-build: a builder returns `BLOCKED` on a verify lock timeout or a cheap-green recipe change, and a lock `BLOCKED` needs no answer

## glue-core 0.4.9 (2026-12-11)
- Build round retro (10 Dec): build-from-spec bans scope-guard tests and quick-spec and write-spec ban scope-guard ACs; orchestrate-build lands one `## Unreleased` heading before a wave and reruns every test after merging main; quick-spec calibrates skill-text estimates to 30–60 min and names behaviour moved between skills
- ux-design step 5 (online tickets retro, 11 Dec): start a (changed) screen from the built screen, reuse the user's own words for labels, and recommend options on the merits
- Spec 029: new diagnose skill: one command that goes red on the bug before any hypothesis, one change at a time, the same command green after the fix. review-code's bug mode moves into it
- Owl writes one `focus` line to the journal for each focus set, done, parked or switched, and at the first focus of the day shows the top 3 open inbox to-dos with suggested 30-minute slots it books only after a yes (spec 027)
- Spec 026: make-verify Doctors check the port owner with the new port-owner.sh, five step-wording gaps closed, pre-commit is quiet on success, writing loads for every draft (Notion included)
- Spec 028: new `core/hooks/glue_status.py` prints open inbox lines, today's journal, the latest Owl focus and the newest hand-off's next step in one call. `me` ("Glue state in one call", including "pick up handoff") and `add-to-glue` step 6 use it under `board: none`
- Retro (online tickets ux-design, 9 Dec): `ux-design` gains four rules: a time budget per stage, shown as `me` says; step 0: check the repo before stating how the app works; step 3: say what a Whiteboard addition will hold before adding it, and look at a Whiteboard, canvas or wireframe file before showing it. `add-to-glue` section 6: a "not done" item carried through two handovers is done first or dropped

## glue-core 0.4.10 (2026-12-11)
- retro: repeated learnings also group lines of one skill by theme; a theme of 3 or more lines becomes one proposal, even at count 1
- writing (promoted from 11 learnings by theme, 11 Dec): a Meeting notes doc type, tone defaults by channel (Slack, Notion pages, feedback), and a new step 7b for applying my edits
- me: each option names what else it changes; anything paid is recommended only after its cost and the free option; a pick-up does an item two hand-offs carried first (from the 7 Dec retro and the PR 73 review)

## glue-core 0.4.11 (2026-12-11)
- Retro (admin kit ui-design, 11 Dec): ui-design gains groundwork before drawing (step 0), test-page rules (step 4: named options, one current-picks page, a Pick step that can't be missed, source kept as a file) and look at the pixels before showing anything (step 8); sign-off 0b shows a second reviewer each batch as it's picked; `me` holds an evidence-backed challenge; writing asks for my rough words for a message sent as me and makes every question say why; add-to-glue section 6: a new handover replaces the old one and carries its "not done" items tagged `carried: N`; `carried: 2` is done first

## glue-core 0.4.12 (2026-12-11)
- Prompt audit (PR 92): the pipeline line in ui-design, devex-design, roadmap and retro now includes `shape` and says `review-design`; the review-doc Critic asks only for misses that change what gets built or how it lands, with no expert role; review-design's Design quality prompt drops the "demanding designer" opener; writing describes `me` as it reads; plan states its no-code rule without capitals

## glue-core 0.4.13 (2026-12-11)
- add-to-glue section 6: a handover's title and first prompt read `<what the next chat does> - <project> handover`, work first, so chat names don't all start the same

## glue-core 0.4.14 (2026-12-13)
- Retro (finance v1 artifact build, 13 Dec): build-from-spec §0 asks for one real sample of each input format before writing a reader, and quick-spec asks for it in its question round; build-from-spec §3 screenshots a claude.ai artifact or hosted page at 390 px and laptop width before its first publish; `me` gains lead mode (take recommended calls, log each, one build plan doc for artifacts); add-to-glue gains a `build-plan` stage, which counts in place of design and spec when picking the next stage
- Review fixes: build-from-spec accepts lead mode's build plan doc as the spec, so its real-input gate and verify step run; lead mode is recorded as a Glue note and named in handovers, so the next chat keeps it

## glue-core 0.4.15 (2026-12-23)
- Retro of the 21–22 Dec playground build run: orchestrate-build names the repo, project and epics in its first reply, asks the owner about every held PR each run, and runs the fresh-context reviewer itself for in-process builders; write-spec adds `needs_owner_before:` (with whether a failure is safe), names kept tests by exact title, and checks storage and caching lines against the serving code
- Spec 030: one naming rule for every Glue hand-off, `<product> - <theme> - handoff` (add-to-glue section 6, with six sections and one closing line used by sign-off section 7, owl's hand-off and the standing-rules template's new 20-turn rule). `me` picks up a chat whose first message ends in `- handoff` by title; `glue_status.py` 0.4.0 prints `Title:` and takes `--match`
- Spec 031: `glue_board.py` writes `~/glue/board.html` for Glue without a board: Owl's focus with minutes used against budget, the next step from the newest hand-off, and the open to-dos. `add-to-glue` (board rule step 3) and Owl (after a focus record) rewrite it under `board: none`; `me` copies it next to `glue_status.py`, which gains data helpers and keeps its output
- Spec 033: the laptop board shows only real to-dos (`(todo)` or `P1`–`P3`), grouped by epic and sorted by priority, with Ideas and the Glue log as collapsed lists, category filters kept in the browser, and a Today strip (meetings, free gaps, plan from Owl's new `owl/today.json`, and today's focus records). Owl sets a line's priority, epic or done only when asked; add-to-glue tags to-dos it parks with `(todo)`. `glue_board.py`, `glue_status.py` and `me` move to `glue-scripts-version: 0.4.1`, so an existing 0.4.0 copy in `~/glue/.glue/` is replaced
- quick-spec estimates each spec from the closest past builds' `Measured:` lines (added to specs 019–032 from their PRs), with sizing by AC count and real runs when none are close, instead of a 30–60 min default; build-from-spec writes the `Measured:` line when it marks a spec done
- Work board (glue-work 0.2.1): the Glue · Work artifact's page now lives in `profiles/work/board/index.html`, with tests (`scripts/test_work-board.sh`, headless Chrome and a stand-in database in `tests/fixtures/work-board/`). Design fixes from the 15 Dec review: phone rows put pills under the title, rows show due dates only, items in the board schema (`desc`, no `num`) read correctly, Today rows on the phone give text the full width, and Next focus is the main focus action on the same row as Pause, Lunch and Extend
- profile-work: `board: 3d712498-0bf9-4bc9-b5fe-ada5baaa1a99` with its `board.url`, in place of `board: none`; `repos: yousuf-mj/glue-harness`; `folder:` stays for telemetry, the journal and hand-offs
- New `fox` skill: at every pipeline hand-off it offers 3 or 4 next steps with one recommended, through a product, design or engineering lens, each with its own playbook. 13 pipeline skills hand back to it and no longer name a fixed next skill or carry a pipeline line. sign-off asks "Approve, and next:" with Fox's options, add-to-glue records the picked step and runs the completeness check (moved from Owl section 2), and Owl keeps the time check and gains its own playbook. "fox, learn from this" turns a transcript into playbook entries, each approved first

## glue-core 0.4.16 (2026-12-23)
- design-sync reads Fox's design playbook at its start, as the playbook says, and uses it only for what it points out: statuses, files and approvals still follow its own modes

## glue-core 0.4.17 (2026-12-24)
- `glue_board.py` saves the category filters only when you change one. It used to save on every load, so when Chrome read a `file://` page's storage as empty after a reload, the choice was overwritten. Chrome can still lose the choice by itself now and then. `glue_board.py`, `glue_status.py` and `me` move to `glue-scripts-version: 0.4.2`, so existing copies are replaced
- `test_glue-board.sh` no longer fails now and then: it opens the board over local HTTP, where Chrome keeps storage reliably, and checks that opening the page saves nothing

## glue-core 0.4.18 (2026-12-25)
- Retro (playground local build run and deploy, 24 Dec): orchestrate-build compares its own effort with the queue's highest `build_effort` before the first build, says so before any call that may need an approval, and rechecks a spec that waited behind others against main; build-from-spec compares each built screenshot with its approved picture, part by part, before the review, and review-code's Spec reviewer gets both

## glue-core 0.5.0, glue-starter 0.1.0, glue-personal 0.3.1, glue-work 0.2.2 (2026-12-26)
- Spec 034: `me`, `owl`, `brain-dump` and `writing` name no person, place or product. They read `## Person`, `## Reading` and `## Voice` from the active profile: a private Notion page (`notes.profile`) for personal, the profile skill for work. `check-names.sh` now guards those four skills
- Spec 035: new `glue-starter` profile for anyone new to Glue. First use starts a short setup that creates a private `Glue profile` page and a task list in their Notion (or a folder). `tasks: notion` makes `add-to-glue` keep tasks as Notion rows, and `mode: light` gives Owl and brain dump a short form and turns the other skills off

## glue-core 0.5.1, glue-starter 0.1.1 (2026-12-26)
- `owl` loads `me` and the active profile itself, and `glue-setup` looks for a profile first, because ordinary chats skip the start-up step that loads them. Saying "Owl" is enough
- README: "New to Glue" installs from a chat, on a phone or tablet

## glue-core 0.5.2, glue-lite 0.1.2 (2026-12-26)
- `glue-starter` is now `glue-lite`, and its skill `profile-starter` is `profile-lite`. Nothing else changes. If you installed `glue-starter`, remove it and install `glue-lite`

## glue-core 0.5.3 (2027-01-01)
- `sign-off`: words that appear on a screen are now chosen on a wording page: numbered text on the screens, three options or your own words, and the screen changes as you pick. The table sits beside it with the same numbers. New `references/wording-page.html` to copy. Words with no screen keep the table in chat
- `ui-design` step 7b uses the same page

## glue-core 0.5.4 (2027-01-01)
- Retro (Playground Reporting, 1 Jan): `quick-design` checks a page is in the right section before restyling it; `shape` asks what never gets used and leaves it out; `shape` sketches use words the app already has

## glue-core 0.5.5 (2027-01-01)
- `retro` runs without asking anything. It takes the team's input from what they said in the chat and the decision log, applies edits they already asked for, and leaves the other skill edits in one open pull request

## glue-core 0.5.6 (2027-01-01)
- `orchestrate-build` keeps a status update during a run: what was decided, asked and found, written after every event so a shortened chat loses nothing. When the queue is finished it runs `retro`
- `retro` reads the status update first and deletes it in its own PR once the retro is written

## glue-core 0.5.7, glue-personal 0.3.2 (2027-01-02)
- New process log: one page per epic that tells how the work got made, from discover to ready for build. It's in Notion with `notes: notion` (new key `notes.process`), else in `<folder>/process/`
- `sign-off` finishes the stage's entry before a stage is signed off
- `retro` has a design retro: it runs from the process log once every spec is ready, before any building. `fox` recommends it then
