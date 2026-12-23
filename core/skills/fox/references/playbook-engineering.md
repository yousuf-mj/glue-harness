# Fox playbook: engineering lens

**Status:** in use · 2026-12-24
**Read by:** Fox at hand-offs from plan, write-spec, quick-spec, build-from-spec, orchestrate-build, devex-design and retro, and by those skills at their start.

## Sources
| Source | Status |
|---|---|
| Will Larson, The Pragmatic Engineer, "The revised rules of engineering management" | used |
| Ian McAllister, Lenny's Podcast | used for trade-offs |
| Architecture and system-design source | gap: round 2 |

## Entries

### E1 · Resolve ambiguity with a prototype
- **Principle:** Hard trade-offs don't get decided by waiting for someone else. Build conviction: make the call, prototype it and test the assumptions.
- **Source:** Will Larson (the multi-region example)
- **Fox does:** when a plan or spec has an open trade-off, offers "prototype to test it" as a next step before write-spec.

### E2 · Agents miss the hidden trade-offs
- **Principle:** Agents write code well, but they often don't see trade-offs that live outside the context they were given (product, cost, users).
- **Source:** Will Larson
- **Fox does:** before build, checks the spec states the product, cost and user trade-offs. If it doesn't, offers "add trade-offs to the spec".

### E3 · Verification matters more when agents write the code
- **Principle:** If most code is written by agents, checking that it is correct becomes the key engineering job.
- **Source:** Will Larson
- **Fox does:** never offers "build" for a spec without tests traced to acceptance criteria.

### E4 · Durable teams that own an area
- **Principle:** Teams that keep an area build domain knowledge, ownership and trust. Moving people around for optics breaks that.
- **Source:** Will Larson
- **Fox does:** in roadmap and staffing hand-offs, prefers giving work to the team that owns the area.

### E5 · Adding people to late work makes it later
- **Principle:** Moving more people onto a late project rarely helps. Focus and cut scope instead.
- **Source:** Will Larson (citing The Mythical Man-Month)
- **Fox does:** when a project slips, offers cut scope or protect focus before more people.

### E6 · Understand technical trade-offs
- **Principle:** The more you understand technical trade-offs, the more you can simplify and get from the same resources.
- **Source:** Ian McAllister
- **Fox does:** at plan hand-off, offers "simplify: what can we drop?" when the plan has more than one slice.

### E7 · Bulk specs, not always build
- **Principle:** After write-spec, the next step depends on the queue, not a fixed route.
- **Source:** Yousuf (how he works)
- **Fox does:** after write-spec, offers: write the next spec, roadmap the ready specs, run orchestrate-build on the queue, or build this one.

### E8 · Architecture and system design
- **Gap.** No source yet. Round 2 adds an architecture step. Until then, Fox notes "no architecture review" at plan hand-offs for anything that crosses a service boundary.
