# glue-harness

My shared AI skills: shaping, planning, fresh-context reviews, docs, learning loop, fox and owl. One core, small profiles per setup.

## New to Glue
You need a Claude account and a Notion account. A phone or tablet is enough.

1. **Install Glue.** Open the Claude app, start a new chat and paste this:
   > Install Glue from https://github.com/yousuf-mj/glue-harness. Add it as a plugin marketplace, then install only these two plugins: glue-core and glue-lite.

   Approve what Claude asks, then ask "Are glue-core and glue-lite both installed?". If Claude can't install them from the chat, go to claude.ai/plugins in a browser, add the marketplace `yousuf-mj/glue-harness` there and install the same two.
2. **Connect Notion.** In the Claude app: Settings → Connectors → Notion.
3. **Set up.** Start a new chat and say "Set up Glue". Answer the questions, or say "skip". Claude creates a private profile page and a task list in your Notion.
4. **Use it.** Start a new chat and say one of these:
   - "Brain dump", then everything on your mind
   - "Owl, what should I do next?"
   - "Owl, I've finished booking the dentist"

You can keep your things in a folder on your computer instead of Notion, but that doesn't work on a phone. Say "change my Glue setup" to change any answer.

## Claude Code (only if the app sync doesn't cover it)
```
claude plugin marketplace add yousuf-mj/glue-harness
claude plugin install glue-core@glue
claude plugin install glue-work@glue
mkdir -p ~/glue && cp -rn ~/.claude/plugins/marketplaces/glue/core/templates/glue-files/. ~/glue/
```
Restart Claude Code. Every session start checks for updates; new versions load next session. To update by hand, run `/update-glue`.
(If the marketplace folder path differs, copy `core/templates/glue-files/` from this repo instead.)

## Claude app (main route)
Customize → Plugins → Personal plugins → + → Add marketplace → from a repository → `yousuf-mj/glue-harness`. Install `glue-core` and one profile (`glue-work` at work, `glue-personal` at home), and turn on **Sync automatically** so every push arrives on its own. Connect `~/glue/` as a folder. Plugins added here also sync to Claude Code, so you may not need the Claude Code install below.

The app doesn't run hooks, so core skills load `me` and `profile-work` as their first step. Chat requests are timed from the first to the last tool call (a lower bound), by `mark.py` installed into `~/glue/.glue/telemetry/`. `glue_status.py` is copied there too and reads inbox, journal, Owl focus and the latest hand-off in one call. `glue_board.py` writes `~/glue/board.html`: open it in a browser to see the focus, next step, today's calendar and plan, and to-dos. Tell Owl 'P1, epic Redline' or 'done' for a line to set its priority and epic or tick it off; the board groups to-dos by epic.

## Rules
- Nothing naming a company, person, system or customer goes in this repo (see docs/adr/0001).
- Glue's private notes never go to GitHub. On the personal profile they live in a private Notion page; at work, in `~/glue/`.
- Skill porting status: docs/skill-status.md
- Local checks, no CI: after cloning, run `git config core.hooksPath .githooks` once. The pre-commit hook runs `scripts/check-frontmatter.py` (skill frontmatter and plugin JSON that claude.ai would reject), `scripts/check-names.sh` and `scripts/check-shared.py` (shared blocks in the review skills must match), and blocks the commit on a hit. Tests: `bash scripts/test_check-frontmatter.sh`, `bash scripts/test_check-shared.sh`.
- `make-verify` writes a repo's own verify skill for a web UI app, an HTTP service or API, or both (laptop path). Its tests: `bash scripts/test_check-verify-skill.sh`, `test_redact-evidence.sh`, `test_parse-origin.sh`, `test_make-verify-wording.sh`, `test_sample-web.sh`, `test_save-exchange.sh`, `test_port-owner.sh`.
- `diagnose` finds a bug's cause from one red command before any hypothesis. Its test: `bash scripts/test_diagnose.sh`.
- `fox` picks the next step at every hand-off: pipeline skills hand back to it and name no fixed next skill. Its three playbooks are in `core/skills/fox/references/`, and Owl's is in `core/skills/owl/references/playbook.md`. Its test: `bash scripts/test_fox.sh`. Its evals: `core/skills/fox/evals/`.
- Core skills never name a mail or calendar provider or tool. They read `## Connectors` from the active profile.

## Profiles
One core, many profiles. Each profile is `profiles/<name>/` with one skill, `profile-<name>`, plus a hook that loads it in Claude Code. Install core plus exactly one profile per setup. Anyone new installs `glue-lite`, which reads their own profile from their Notion. On a personal laptop install `glue-personal` (`profiles/personal`) instead of `glue-work`.

### Glue
Each profile skill has a `## Glue` section that says where Glue lives. One `key: value` line per key; a missing key counts as unset. Core skills read these keys and never name a board, Notion database or repo themselves (`bash scripts/check-names.sh` checks `core/` for them, and `core/` and `profiles/` for old game words).

| Key | Value |
|---|---|
| `board` | The Glue board's artifact slug, or `none`. With `none`, no skill creates, moves or keys tickets, and events go to `<folder>/inbox.md` |
| `board.url` | The board's link (only when `board` is set) |
| `folder` | The private Glue folder, for example `~/glue/` |
| `repos` | Comma-separated `owner/name` repos whose events may reach the board; may be empty |
| `missed-updates` | Notion data source for parked updates (board writes, or inbox lines when the folder can't be reached), or `none` |
| `missed-updates.url` | The Notion page link (only when `missed-updates` is set) |
| `notes` | `notion` to keep standing rules, inbox, journal, learnings, people and the process log in Notion; unset keeps them in `<folder>` (`add-to-glue`'s Notes rule) |
| `tasks`, `tasks.tracker` | `notion`, and the Notion data source that holds the task list (`add-to-glue`'s Tasks rule). Unset: tasks live on the board or in the folder |
| `mode` | `light` runs only `owl`, `brain-dump`, `writing`, `add-to-glue` and `glue-setup`, in their short form. Unset: everything runs |
| `owner`, `setup` | On a `Glue profile` page only: whose profile it is, and whether first-time setup is `started` or `done` |
| `notes.profile` | The Notion page that holds `## Person`, `## Reading` and `## Voice`, when they aren't in the profile skill itself |
| `notes.rules`, `notes.inbox`, `notes.journal`, `notes.learnings`, `notes.people`, `notes.process` | The Standing rules page link and the five Notion data sources (only when `notes: notion`) |

With no profile, or two, a skill asks which profile applies; unattended, it writes nothing and reports `Glue not updated: no profile`. The full rule is in `add-to-glue`.

### Person, Reading and Voice
Core skills never name a person, a place or a preference. They read these three sections from the active profile: on the Notion page `notes.profile` for personal, in the profile skill for work.

| Section | Holds |
|---|---|
| `## Person` | `name`, `id` (a short slug for records), `timezone` (IANA name), `spelling`, `people` (who they share work with), `epics` (Owl's epic names). A missing key counts as unset |
| `## Reading` | How they like replies. With none, `me` uses short chunks, summary first and one next step |
| `## Voice` | Rules for text sent in their name, or `voice: <file>` for a file in the profile skill's folder |

### Connectors
Each profile skill has a `## Connectors` section that names the mail and calendar tools for that setup. One `key: value` line per key; the value is the tool name, with any call notes in brackets.

| Key | Value |
|---|---|
| `suite` | The suite's name, for the reader only |
| `calendar.search` | Tool that lists events, with the arguments for "all events in a time range, oldest first" |
| `calendar.create` | Tool that creates an event |
| `calendar.times` | How the tool returns times, and how to show them |
| `calendar.day` | Working day, `HH:MM–HH:MM`, used for free blocks |
| `mail.search` | Tool that searches mail |
| `mail.draft` | Tool that creates a draft (never sends) |

A missing key means not connected. Skills then carry on and say `📅 Calendar not connected` or `✉️ Mail not connected` in one line.

## Mods
- `mods/token-meter/`: Claude app mod showing usage limits and a keep-warm toggle. Load it with `claude --plugin-dir mods/token-meter`.
