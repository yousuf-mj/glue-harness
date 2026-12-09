# Specs: make-verify

Design: [docs/designs/make-verify.md](../../docs/designs/make-verify.md) (approved 2026-12-09). Wording: [docs/designs/make-verify-wording.md](../../docs/designs/make-verify-wording.md). Decision log: [docs/decisions/make-verify.md](../../docs/decisions/make-verify.md).

## Summary
- `make-verify` writes a verify skill for a repo, and build-from-spec then proves each change the same way every time.
- This set covers the laptop path, which is the work profile (GitLab or GitHub, local evidence): web apps (019), service apps (020), and build-from-spec using the skill (021).
- The personal cloud path (022) is not written yet: it needs the cloud spike (slice 0) first.
- Status: drafts, waiting for review and your sign-off.

| ID | Title | Status | Depends on | Ships in |
|---|---|---|---|---|
| [019](019-make-verify-web.md) | make-verify: verify skills for web UI apps, at the laptop | draft (review rounds 1 and 2 applied) | none | next minor |
| [020](020-make-verify-service.md) | make-verify: service and API apps | draft (review rounds 1 and 2 applied) | 019 | next minor |
| [021](021-build-uses-verify.md) | build-from-spec uses a repo's verify skill, at the laptop | draft (review rounds 1 and 2 applied) | 019, 020 | next minor |
| 022 | Personal cloud path: evidence commits, REST PR actions, squash merge | not written (waits for the cloud spike, slice 0) | 0, 019 to 021 | |

## Dependency order
019 → 020 → 021. Spec 022 comes after the cloud spike (a run with you, not a spec) and 021.

## Not specs
- **Slice 0, cloud spike:** a run in a cloud session on `playground-app`, personal profile only. It settles the round 3 items listed in [the review log](../../docs/reviews/2026-12-07-make-verify.md).
- **Acceptance runs:** one at the laptop on a real work repo after 021, one in a cloud session after 022. Findings go to `retro`.

## Decisions
- Laptop first; the cloud path is split out into 022 (you, 2026-12-09).
- Build-from-spec's detail moves to a reference file to keep it under 90 lines; other hosts get the non-GitHub behaviour; `save-exchange.sh` takes structured arguments (you, 2026-12-09).
- The verify lock goes stale by timestamp, with no PID (you, 2026-12-09).
- `disable-model-invocation` is not used (decided for you).
- Wording rows #1 to #32 chosen by tier rules (decided for you).

## Your actions
- [ ] Approve 019, 020 and 021, or say what to change (blocks build)
- [ ] Run slice 0 with me when you want the personal cloud path (blocks 022 only)
