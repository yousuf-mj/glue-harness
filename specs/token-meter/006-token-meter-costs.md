# 006 · Token meter: ping estimate and session cost

Status: in-progress
Route: feature
Depends on: 005 (done)

## Scope
Before the first keep-warm ping, the bar shows what one ping is likely to cost. The bar also shows the whole session's cost estimate, all the time.

## Out of scope
- Prices for any model not in the mod's price table (those fall back to "price shown after first ping")
- Fetching prices from the internet, or a price setting for the person to edit
- A breakdown of session cost by model, turn or tool
- Changing how an answered ping's cost is measured (stays as AC-05.7)

## Design
No new design file. Same tokens and type as spec 005 (`docs/designs/token-meter-ui/design-system.md`): new text uses `text-muted` at the bar's body size. Placement is set by the ACs below.

## Facts from the mod API (checked 2026-11-30, engine 2.1.331)
- Conversation size: `$.session.usage().context.tokens`, the input tokens the last response was answered over. Absent before the first response.
- Model: `turn.complete`'s `usage` is one `TurnUsage` object (not a list), whose `model` is the turn's last response's model. The mod keeps `usage.model` of the last main-loop turn. *(Corrected during the build, 2026-12-01: the spec said `usage[]`.)*
- Session cost: `$.session.usage().cost?.usd`, an estimate that already includes the mod's own pings. Absent where the host keeps no cost ledger.
- `session.measure`'s input carries the same `context` and `cost` as `$.session.usage()`, so the mod reads both from the event. *(Added during the build.)*
- The API has no price list, so the mod carries its own.

## Acceptance criteria
- **AC-06.1** The mod has a price table: model id prefix → cache-read price in US dollars per million tokens. It covers every current Opus, Sonnet and Haiku model, with prices copied from Anthropic's pricing page on the build day; the build records the page and date in a comment above the table. A model id matches a row when it starts with that row's prefix; when several rows match, the longest prefix wins. *(Corrected during the build: prices differ by model version within a family, for example Opus 5.5 $0.20 and Opus 5 $0.50, so each version has its own row, and `claude-opus-5` is a prefix of `claude-opus-5-5`. Haiku 5.5's row carries its higher price for prompts over 100,000 tokens.)*
- **AC-06.2** Ping estimate = `context.tokens` × the matched cache-read price ÷ 1,000,000. While keep warm is on and no ping has been answered yet this session, the bar shows "about $X per ping, est." where the per-ping cost goes today (desktop: before "off in N min"; phone: on the cost line). `$X` uses the existing `usd()` format.
- **AC-06.3** While keep warm is off (not idle-stopped, not paused) and there is a reading, the bar shows "about $X per ping, est." on the right of the toggle (desktop) or on the cost line (phone), so the cost is visible before turning it on. Once a ping has been answered, the off state shows "$A per ping, est." from the last answered ping instead.
- **AC-06.4** When the model has no row in the table, or `context.tokens` is absent, the estimate text is "price shown after first ping". Once a ping is answered, the measured "$A per ping · $B so far, est." text from AC-05.7 replaces any estimate.
- **AC-06.5** From the first reading, the bar shows "Session $C est." on the desktop after the Week gauge and on the phone's second line, whether keep warm is on, off or paused. `$C` is `cost.usd` in `usd()` format, and updates on every `session.measure` that reports a cost change. When `cost` is absent, nothing is shown in its place.
- **AC-06.6** The session cost has a screen-reader text: "Session cost so far, about $C, estimate". The terminal line gains "· session $C est." at its end: `5h 78% ▲14 1h48m · wk 34% · warm on $0.04 est. · session $1.24 est.`

## Tests (`claude plugin test mods/token-meter`, through the hooks module, fake clock, seeded `session.measure` and `turn.complete`)
- T9 → AC-06.1, AC-06.2: a turn on an Opus model with 200,000 context tokens, keep warm on → "about $X per ping, est." with X from the table row; a ping answered → the measured text replaces it
- T10 → AC-06.3: keep warm off with a reading → estimate on the right; after one answered ping and turning off → "$A per ping, est."
- T11 → AC-06.4: model `unknown-model-1` → "price shown after first ping"; no `context.tokens` → the same text
- T12 → AC-06.5, AC-06.6: `cost.usd` 1.24 → "Session $1.24 est." with keep warm off, on and paused; cost 1.30 on the next measure → "$1.30"; no `cost` → no session text; terminal line ends "· session $1.30 est."; alt text present

## Contracts
`$.state['token-meter'].warm` gains `lastModel: string | null` (default `null`). `readings` gains `contextTokens: number | null` and `sessionUsd: number | null` (default `null`). No contract outside the mod.

*(Made exact during the build: `readings` was a plain list of rate-limit readings, which can't carry fields, so it becomes `{ limits: Reading[]; contextTokens: number | null; sessionUsd: number | null }`. The atom is tagged `shape: 'readings-2'`, so a list kept by the older build is dropped, not migrated: it reads as the empty initial value. That loses nothing, because a reload runs `session.start` again, which already clears the readings and turns keep warm off; the bar fills again at the next `session.measure`.)*

## Default states
- Session cost: hidden until the first reading with a `cost`.
- Ping estimate: hidden until the first reading; then the estimate or "price shown after first ping".

## Files likely to change
- `mods/token-meter/hooks/register.tsx`, `hooks/register.test.tsx`, `types/index.d.ts`, `README.md` (one line: the price table needs updating when prices change)
- Developed in the session's mods folder so it hot-reloads, then copied to `mods/token-meter/`

## Docs and guides to update
- `docs/designs/token-meter-ui/screens.md`: add the session cost after the Week gauge, and the "about $X per ping, est." state of the keep-warm text
- `docs/designs/REGISTER.md`: token meter note → "Spec 006: ping estimate and session cost"; screenshot replaced after the build check
