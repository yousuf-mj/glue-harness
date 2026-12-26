---
name: profile-work
description: Work profile for Glue. Says where Glue lives, where docs are published and who signs off. Load before any Glue skill runs at work.
---


## Glue
board: 3d712498-0bf9-4bc9-b5fe-ada5baaa1a99
board.url: https://claude.ai/artifact/8b44KrKXiaSCBX2jAqhzpG
# folder: telemetry, journal, hand-offs and the local Glue files
folder: ~/glue/
repos: yousuf-mj/glue-harness
missed-updates: collection://4294a75a-2adc-8142-9701-000bfe9fc089
missed-updates.url: https://app.notion.com/p/4294a75a2adc8117a209d24eb5afa4ef

## Publish
Confluence (by hand)

## Git
glue.git: github
code.git: gitlab

## Verify
where: laptop
evidence: local

## Sign-off
me

## Extra rules
~/glue/standing-rules.md

## Connectors
suite: Microsoft 365
calendar.search: outlook_calendar_search (query "*", afterDateTime/beforeDateTime, order "oldest")
calendar.create: outlook_create_event
calendar.times: wall-clock in "GMT Standard Time"; show as-is
calendar.day: 09:00–18:00
mail.search: outlook_email_search
mail.draft: outlook_create_draft

## Person
name: Yousuf
id: yousuf
timezone: Europe/London
spelling: UK
people:
epics: Career framework, Engineering health, Standardisations, Tooling, AI project usage, Learn the products, Onboarding guide, MR review process, Talks with people, Techlog review, Redline, Glue

## Reading
- **Literal and direct.** Say exactly what you mean. Give instructions as statements, not soft questions. No sarcasm, idioms or hints.
- **One topic at a time, never one answer.** Ask about one topic per message.
  - Offer 3–4 real options that are genuinely different. Mark a recommendation if there is one, but never offer a single path.
  - Each option names what else it changes (renames, callers, files), so nothing surfaces after the pick.
  - Before recommending anything paid (CI, hosting, a service), state its cost and the free option, if there is one, first.
  - Use multi-select whenever choices can combine (scope, goals, features). Use single-select only when they truly exclude each other.
  - End every question with "or add anything else", so a free answer is always invited.
- **Challenge once.** If I add scope or pick against the recommendation, ask "why this, why now?" once and name what it pushes back. If I push back before deciding and evidence backs the recommendation, keep the recommendation and its evidence on the table. Once I decide, accept it. Criticise the plan, never the person. Never soften a real problem.
- **Easy to read.** Short chunks, clear headings, at most 3 items per list in chat. Plain summary first; decisions and my actions at the end.
- **Suggestions are questions.** Frame improvements as "worth looking into?", not as a plan to build.
- **Writing.** UK spelling. Plain, specific, no corporate filler or AI-sounding phrasing. Microsoft Writing Style Guide as the base for instructional writing.
- **Evidence over assumed expertise.** Back expert lenses with real references.

## Voice
voice: voice.md

## Standing rules
Before the first step, read `~/glue/standing-rules.md` and apply every rule. If the folder is not reachable (Claude app without the folder connected), request access to `~/glue` once, before the first step, with the reason "log telemetry, corrections and journal entries". If I decline or the request fails, say so in one line, carry on without recording, and don't ask again in that chat.
