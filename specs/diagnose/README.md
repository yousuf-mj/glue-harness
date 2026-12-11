# Specs: diagnose

## Summary
- A core skill, `diagnose`, that gets one command red on a bug before any hypothesis, and takes over review-code's bug mode. Adapted from Matt Pocock's `diagnosing-bugs`.
- Status: done 2026-12-10 (approved by the owner in advance; built on feat/029-diagnose).

| ID | Title | Status | Depends on | Ships in |
|---|---|---|---|---|
| [029](029-diagnose.md) | diagnose skill gets a red command before any hypothesis | done | none | glue-core next patch |

## Follow-up
- Once spec 021 is done, a small spec adds a pointer from build-from-spec §1 to `diagnose` for a test that still fails after two fix attempts.
