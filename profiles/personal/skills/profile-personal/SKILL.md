---
name: profile-personal
description: Personal profile for Glue. Says where Glue lives, where docs are published and who signs off. Load before any Glue skill runs on a personal setup.
---

## Glue
board: 74ef3f29-ee4e-4a18-9987-c80792cc1b88
board.url: https://claude.ai/artifact/FSVjt7tWMt8kusiq46Kv7y
folder: ~/glue/
repos: yousuf-mj/playground-app, yousuf-mj/glue-harness
missed-updates: collection://41c69e9e-1be4-81b6-bb7a-000b29671d6d
missed-updates.url: https://app.notion.com/p/41c69e9e1be48178a0ecdcb040bbda1b

## Publish
Repo docs and the claude.ai Project

## Git
glue.git: github
code.git: github

## Verify
where: laptop+cloud
evidence: pr-commit

## Sign-off
me, plus my partner for the product calls `sign-off` names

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

## Standing rules
Before the first step, read `~/glue/standing-rules.md` and apply every rule. If the folder is not reachable, request access to `~/glue` once, before the first step, with the reason "log telemetry, corrections and journal entries". If I decline or the request fails, say so in one line, carry on without recording, and don't ask again in that chat.
