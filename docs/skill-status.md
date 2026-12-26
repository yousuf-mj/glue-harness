# Skill status

Every skill is in `core/skills/` and loads as-is. Port each one in turn: add a step 0 "load the `me` skill and the active `profile-<name>` skill", remove personal parts, use the vocabulary project / epic / ticket, record to Glue as the profile says.

| Skill | Wave | Status | Notes |
|---|---|---|---|
| shape | 1 | copied | |
| plan | 1 | copied | Renamed in spec 016 |
| review-doc | 1 | copied | Spec 016: doc mode |
| review-design | 1 | copied | Spec 016: stage and design modes |
| review-code | 1 | copied | Spec 016: code mode; bug mode moved to diagnose (spec 029) |
| sign-off | 1 | copied | Split: reading rules now in the `me` skill; Christine/Playground parts move to personal profile |
| fox | 1 | done | New: offers the next step at every hand-off through a product, design or engineering playbook; turns a source into playbook entries |
| owl | 1 | copied | Spec 034: person, time zone and epics come from the profile. Glue checks need the files adapter; uses the calendar from `## Connectors` (spec 004); logs focus changes to the journal; shows the top 3 inbox to-dos with slots (spec 027); reads its own playbook at named moments; hand-off checklist moved to add-to-glue |
| me | 1 | done | Replaces core/me.md so the Claude app gets it too |
| owl | 1 | copied | Glue checks need the files adapter; uses the calendar from `## Connectors` (spec 004) |
| me | 1 | done | Replaces core/me.md so the Claude app gets it too. Spec 028: Glue state in one call. Spec 034: personal preferences moved to the profile |
| profile-work | 1 | done | In profiles/work; Claude app equivalent of the hook |
| writing | 1 | done | Spec 034: voice and spelling come from the profile. New: doc types, Microsoft-based style rules, layout, wording table, reader check, humanizer pass, references |
| journal | 1 | done | New: fast append-only daily log in Glue `journal/`, evening wrap with open loops to inbox; `focus` tag from Owl (spec 027) |
| people | 1 | done | New: private profiles in Glue `resources/people/`, fed by journal meet lines (spec 001); fills meetings from the calendar invite (spec 003) |
| learn | 1 | to write | New: Friday review, promotions, scrub check, estimates |
| add-to-quest | 2 | copied | Rename to add-to-glue; drop quest/saga |
| quick-spec | 2 | copied | |
| quick-design | 2 | copied | |
| brain-dump | 2 | ported | Spec 034: loads the profile, names no one |
| retro | 2 | copied | Overlaps with learn: decide what stays |
| discover | 3 | copied | |
| ux-design | 3 | copied | |
| ui-design | 3 | copied | |
| devex-design | 3 | copied | |
| write-spec | 3 | copied | |
| build-from-spec | 3 | copied | |
| open-pr | 2 | done | New: names the branch <prefix>/<summary>, opens the PR, reviews it and merges small clean ones (specs 023, 024) |
| diagnose | 2 | done | New: one red command before any hypothesis; replaces review-code's bug mode (spec 029) |
| roadmap | 3 | copied | Notion today; needs a Jira-shaped adapter |
| orchestrate-build | 3 | copied | |
| design-sync | 3 | copied | |

Status: copied → ported → tested.
Not in this repo: humanizer (install the humanizer plugin separately).
