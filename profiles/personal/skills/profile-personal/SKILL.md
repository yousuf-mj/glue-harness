---
name: profile-personal
description: Personal profile for the harness. Says where Glue lives, where docs are published, who signs off and which vocabulary to use. Load before any harness skill runs on a personal setup.
---

## Glue
type: artifact (the shared Glue tracker, through `add-to-quest`)
path: ~/glue/ (standing rules, journal and people only)

## Publish
Repo docs and the claude.ai Project

## Sign-off
me, plus my partner for the product calls `sign-off` names

## Core version
>=0.1.0 <0.2.0

## Extra rules
~/glue/standing-rules.md

## Connectors
suite: Google + Notion Calendar
calendar.search: notion-calendar-list-events (all events in the range, oldest first)
calendar.create: notion-calendar-create-events
calendar.times: as the tool returns them; show in local time
calendar.day: 09:00–22:00
mail.search: Gmail search_threads
mail.draft: Gmail create_draft

## Vocabulary
realm · saga · quest

## Standing rules
Before the first step, read `~/glue/standing-rules.md` and apply every rule. If the folder is not reachable, request access to `~/glue` once, before the first step, with the reason "log telemetry, corrections and journal entries". If I decline or the request fails, say so in one line, carry on without recording, and don't ask again in that chat.
