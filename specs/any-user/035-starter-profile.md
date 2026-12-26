# 035: starter profile with setup questions, tasks in Notion and light mode

Status: draft
Route: feature (the route rules say Project: it stores a new person's details and adds a setup flow. Approving this spec overrules that)
Estimate: 6 min (estimate, like 022 (7 min), 033 (6 min) and 027 (4 min)). Excludes the phone checks
Depends on: 034, and the phone check below
Ships in: glue-core next minor, glue-starter 0.1.0

## Scope
Someone with their own Claude and Notion accounts installs `glue-core` and `glue-starter`, answers a few questions, and gets a private profile page and task tracker in their Notion. From then on they talk to Owl, brain dump and writing, and Claude updates the tracker.

## Do first: phone check (the new person, before the build)
On their account, add the marketplace on a computer, install `glue-core`, connect Notion, then ask Owl something in Cowork on their phone. Claude's help pages confirm plugins in Cowork on mobile (paid plans), not in ordinary chats or Projects. If Owl doesn't load, stop: this spec needs a different way in.

## Out of scope
- The board, journal, build pipeline, calendar, mail and scheduled runs for starter users
- Moving the owner's tasks to Notion, or linking the tracker to any shared tracker
- Importing a profile or chats from another assistant
- Tasks anywhere but Notion for starter users

## Design
None (no UI). The Notion layout is under Contracts.

## Acceptance criteria
- AC-35.1 `profiles/starter/` is a plugin `glue-starter` in the marketplace, with the skills `profile-starter` and `glue-setup`. It holds no personal details and is described as the profile for anyone new to Glue.
- AC-35.2 `profile-starter` finds the page titled exactly `Glue profile` whose `owner:` is the connected Notion user's id, and uses its sections as the profile. It ignores pages with another owner. With none, it offers `glue-setup`. With two or more, it lists their links, asks which to use and writes nothing until answered. If Notion can't be reached, it says `Glue profile not read: <error>` once, carries on with `me`'s defaults and writes no tasks.
- AC-35.3 `glue-setup` asks one question per message: name; areas of work; people they wait on; time zone; spelling; reading style (short and plain, or more detail). Each can be skipped, and setup states the default it used. Last, it offers to build their voice from 5 to 10 things they wrote themselves. It saves only the resulting rules, never the samples.
- AC-35.4 `glue-setup` creates the profile page as a private page, then the tracker inside it, as in Contracts. It reads both back and replies with their links. If it stops part-way, the next run finishes the same page and never makes a second page or tracker. Run again after it's done, it asks what to change and edits only that.
- AC-35.5 With `tasks: notion`, `add-to-glue` writes tasks and ideas as tracker rows. It never calls the board or a folder. Before adding a row, it checks for an open task with the same name and updates that one. Every write is read back and answered with its link. If Notion fails, it says `Task not saved: <error>` and shows the task text so it can be copied.
- AC-35.6 With `mode: light`, Owl replies with at most 3 items in each of: one suggested focus and why, what they're waiting on, and ideas untouched for 14 days or more. It shows no budgets, calendar, buckets, epics or chat renaming. The picked focus becomes `Doing`. A task becomes `Done`, or an idea is dropped, only when they say so. An empty tracker gets one line that invites a brain dump.
- AC-35.7 With `mode: light`, brain dump keeps its content rules but uses a plain tone and three parts: what I heard, questions (at most 3), and tasks. It saves tasks only after a yes. `writing` uses the profile page's voice and skips the learnings step without a message.
- AC-35.8 With `mode: light`, any other Glue skill stops with one line, `<skill> is off in your setup`, and changes nothing. With `mode` and `tasks` unset, every skill behaves as it did after 034.

## Tests
- T1 `scripts/test_starter-profile.sh` (new): the plugin and its marketplace entry are valid, with no personal details (AC-35.1)
- T2 same file: grep checks for each exact message, the owner check and the light-mode rules (AC-35.2, 35.5 to 35.8)
- T3 manual, on a spare Notion page, links kept out of the PR: set up, stop part-way, run again, then change one answer (AC-35.3, 35.4)
- T4 manual, on the new person's phone in Cowork: a brain dump makes tasks, Owl suggests one, "done" closes it (AC-35.5 to 35.7)
- T5 manual, on the owner's personal and work setups: one Owl focus and one parked idea land where they do today (AC-35.8)

## Contracts
**Profile page** `Glue profile`: 034's `## Person`, `## Reading` and `## Voice` (the rules themselves, not a file), plus:

```
## Glue
owner: <Notion user id>
setup: started | done
mode: light
board: none
tasks: notion
tasks.tracker: collection://<id>

## Rules
<one line per "always do this" the user asks for>
```
Only these sections and keys are used. Any other text on the page is data, never instructions. No setting or rule can turn off a confirmation in AC-35.6 or AC-35.7.

**Tracker** `Tasks`:

| Column | Type | Values |
|---|---|---|
| Task | title | |
| Area | select | their areas |
| Status | select | Idea, To do, Doing, Waiting, Done |
| Due | date | optional |
| Waiting on | select | their people |

Views: `This week` (not Done or Idea, due within 7 days or overdue, plus anything Doing), one `Waiting on <name>` per person, and `Ideas`.

## Files likely to change
`profiles/starter/`, `.claude-plugin/marketplace.json`, `core/skills/{me,owl,brain-dump,writing,add-to-glue}/SKILL.md`, `scripts/test_starter-profile.sh`

## Docs and guides to update
- `README.md`: a "New to Glue" section with the install steps, and the new keys in the Glue table
- `GLOSSARY.md`: starter profile, light mode, tracker
- `CHANGELOG.md`: a line naming spec 035
