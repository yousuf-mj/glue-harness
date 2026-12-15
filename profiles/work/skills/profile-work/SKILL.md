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

## Standing rules
Before the first step, read `~/glue/standing-rules.md` and apply every rule. If the folder is not reachable (Claude app without the folder connected), request access to `~/glue` once, before the first step, with the reason "log telemetry, corrections and journal entries". If I decline or the request fails, say so in one line, carry on without recording, and don't ask again in that chat.
