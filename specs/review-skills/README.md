# Specs: review skills

## Summary
- Two quick-specs that come out of comparing Glue with pstack, Matt Pocock's skills and Addy Osmani's agent-skills ([docs/reviews/2026-12-07-external-skill-packs.md](../../docs/reviews/2026-12-07-external-skill-packs.md)).
- 016 splits `goldfish-review` into `review-doc`, `review-design` and `review-code`, renames `elephant-plan` to `plan`, and retires the Goldfish and Elephant words. Nothing else changes.
- 017 adds proof, plumbing and lenses on top of 016.
- Status: approved 2026-12-07 (by you).

| ID | Title | Status | Depends on | Ships in |
|---|---|---|---|---|
| [016](016-review-split.md) | Split the review skill in three and retire the metaphor | approved | none | glue-core 0.3.0 |
| [017](017-review-improvements.md) | Review improvements: proof, plumbing and lenses | approved | 016 | glue-core 0.3.1 |

Build order: 016, then 017.

## Decisions
- Three review skills, not two, because design reviews will grow (by you, against the two-skill recommendation)
- Plain `review-*` names, and the Goldfish and Elephant metaphor retired everywhere (by you, against the `goldfish-*` recommendation)
- `elephant-plan` becomes `plan`, and restructuring ships before the improvements (agent recommendation, confirmed by you)
- Severity stays blocker / major / nit; a finding that can't be proven is capped at major; the performance lens runs on a list of triggers (agent recommendation, confirmed by you)
- The second model runs only on request (by you, against the run-if-installed recommendation)
- Bug mode moves as it is; a `diagnose` skill is parked
