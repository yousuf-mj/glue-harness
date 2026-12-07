# Specs: build skills

## Summary
- Quick-specs for `build-from-spec` and `orchestrate-build` that come out of comparing Glue with pstack, Matt Pocock's skills and Addy Osmani's agent-skills ([docs/reviews/2026-12-07-external-skill-packs.md](../../docs/reviews/2026-12-07-external-skill-packs.md)).
- 018 adds no-cheap-green and noticed-list rules to build-from-spec, and gives both skills one majors rule.
- Status: approved 2026-12-07 (by you).

| ID | Title | Status | Depends on | Ships in |
|---|---|---|---|---|
| [018](018-build-guardrails.md) | Build guardrails: no cheap green, noticed list, one majors rule | approved | 017 | glue-core 0.3.3 |

## Decisions
- In: no cheap green, noticed list, majors rule. Out: red evidence per AC, proof ladder in Risk (by you)
- Majors: fix the reproduced ones, note the `reasoned, not run` ones, in both skills (agent recommendation, confirmed by you)
- Noticed items: a PR list plus one Glue inbox line pointing to the PR (agent recommendation, confirmed by you)
- Parked: a per-repo verify skill, from pstack `create-verification-skill`
