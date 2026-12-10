# Specs: glue-status

## Summary
- One script reads Glue's inbox, journal, Owl focus and latest hand-off in one call, so a Glue read is one tool call, not four.
- Status: done 2026-12-10 (approved by the owner in advance; PR open).

| ID | Title | Status | Depends on | Ships in |
|---|---|---|---|---|
| [028](028-glue-status.md) | glue status reads Glue state in one call | done | none | glue-core, next patch release |

## Follow-up
Owl and journal adopt the script after spec 027 lands (027 is changing both skills).
