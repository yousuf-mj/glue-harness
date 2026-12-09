# 006 · Token meter: ping estimate and session cost

Status: done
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
- **AC-06.2** Warm-up estimate = `context.tokens` × the matched cache-read price × 12.5 ÷ 1,000,000: the cost of writing the conversation into the cache (1.25× base input for a 5-minute cache, where a cache read is 0.1×; changed 2026-12-07 after use). *(Changed 2026-12-09 after use: when `promptCache.ttl` is `1h`, the multiplier is 20 (a 1-hour write is 2× base input), not 12.5. With no `ttl` reported it stays 12.5.)* While keep warm is on and no ping has been answered yet this session, the bar shows "~$X to warm up" where the per-ping cost goes today (desktop: before "off in N min"; phone: on the cost line). `$X` uses the existing `usd()` format.
- **AC-06.3** While keep warm is off (not idle-stopped, not paused) and there is a reading, the bar shows "~$X to warm up" on the right of the toggle (desktop) or on the cost line (phone), so the cost is visible before turning it on. Once a ping has been answered, the off state shows "$A per ping, est." from the last answered ping instead.
- **AC-06.4** When the model has no row in the table, or `context.tokens` is absent, the estimate text is "price shown after first ping". Once a ping is answered, the measured "$A per ping · $B so far, est." text from AC-05.7 replaces any estimate.
- **AC-06.5** From the first reading, the bar shows "Sesh $C" on the desktop after the Week gauge and on the phone's second line, whether keep warm is on, off or paused. `$C` is `cost.usd` in `usd()` format, and updates on every `session.measure` that reports a cost change. When `cost` is absent, nothing is shown in its place.
- **AC-06.6** The session cost has a screen-reader text: "Session cost so far, about $C, estimate". The terminal line gains "· session $C est." at its end: `5h 78% ▲14 1h48m · wk 34% · warm on $0.04 est. · session $1.24 est.`
- **AC-06.7** *(added 2026-12-07 after use)* From the first `session.measure` that carries `promptCache.expiresAt`, the bar shows when the main conversation's cache goes cold: "Cold in 52m" ("1h 00m" from an hour), then "Cache cold" once it has passed. It counts from the app's own figure, so it follows the cache lifetime in use (1 hour on a subscription, 5 minutes on API credits). Desktop: after the session cost; phone: on the second line, before it; terminal: "· cold in 52m". Its `alt` reads "Prompt cache warm, goes cold in 52 minutes, 1-hour cache". The switch is now text inside the Keep warm button, so a click on it toggles too.
- **AC-06.8** *(added 2026-12-09 after use)* The Keep warm switch is a text pill: a rounded left cap `◖`, four cells of track colour holding the knob `●` at the left (off) or right (on, paused), and a right cap `◗` in the track colour. It sits inside the Keep warm `Button`, so a click on it toggles. Colours are unchanged.
- **AC-06.9** *(added 2026-12-09 after use)* On the desktop and phone, "Cold in 52m" gets a small drain ring in front of it, drawn like the 5h and Week rings but not pressable. The arc is the share of the cache lifetime left (60 minutes on a `1h` cache, 5 minutes otherwise), in whole percent: green above 50%, amber from 10% to 50%, red below 10%. Once cold it shows an empty grey ring and "Cache cold". The ring's `alt` is the existing cold-time sentence.

## Tests (`claude plugin test mods/token-meter`, through the hooks module, fake clock, seeded `session.measure` and `turn.complete`)
- T14 → AC-06.8: the Button holds ◖ and ◗; off reads "●   ", on reads "   ●"
- T15 → AC-06.9: ring arc 87% green with 52 of 60 minutes left; 50% amber at 30; red at 5; empty and grey when cold; 5-minute cache uses 5 minutes
- T9 → AC-06.1, AC-06.2: a turn on an Opus model with 200,000 context tokens, keep warm on → "~$X to warm up" with X from the table row; a ping answered → the measured text replaces it
- T10 → AC-06.3: keep warm off with a reading → estimate on the right; after one answered ping and turning off → "$A per ping, est."
- T11 → AC-06.4: model `unknown-model-1` → "price shown after first ping"; no `context.tokens` → the same text
- T12 → AC-06.5, AC-06.6: `cost.usd` 1.24 → "Sesh $1.24" with keep warm off, on and paused; cost 1.30 on the next measure → "$1.30"; no `cost` → no session text; terminal line ends "· session $1.30 est."; alt text present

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
- `docs/designs/token-meter-ui/screens.md`: add the session cost after the Week gauge, and the "~$X to warm up" state of the keep-warm text
- `docs/designs/REGISTER.md`: token meter note → "Spec 006: ping estimate and session cost"; screenshot replaced after the build check

## Findings
Written by the builder, 2026-12-01.

**Wrong or unclear in the spec**
- *Price table keyed by family:* "Model family → price" can't work. Cache-read prices differ by version within a family (Opus 5.5 $0.20, Opus 5 to 4.5 $0.50; Sonnet 5.5 $0.10, Sonnet 5 $0.20, Sonnet 4.6 $0.30), and `claude-opus-5` is a prefix of `claude-opus-5-5`. The table has one row per version, and the longest prefix wins. AC-06.1 is corrected above.
- *Haiku 5.5 has two prices:* it charges $0.01 up to 100,000 prompt tokens and $0.05 above. Its row carries both, and the estimate picks one by `context.tokens`.
- *`usage` is not a list:* `turn.complete`'s `usage` is one `TurnUsage` object, already holding the last response's `model`, not a `usage[]` list. The Facts section is corrected.
- *`readings` can't gain fields as it was:* the spec said `readings` "gains" two fields, but it was a plain `Reading[]`. It is now `{ limits, contextTokens, sessionUsd }`, declared `Shaped<Readings>` with `shape: 'readings-2'`, so a value from the 005 build is dropped, not misread. Commit e46bab3's message says the readings "migrate". They don't: they are dropped, and `session.start` clears them on a reload anyway. The Contracts note is correct.
- *Two meanings of "reading":* "From the first reading" (AC-06.5) clashes with "first reading with a `cost`" (Default states). I built the second: the session cost shows whenever the last `session.measure` carried a `cost`, even with no rate-limit reading (for example, off a subscription).
- *What "current" covers:* "Every current Opus, Sonnet and Haiku model" leaves out the retired models (Opus 4.1 and 4, Sonnet 4.5 and 4), Fable and Mythos. They get "price shown after first ping". Provider-prefixed ids such as Bedrock's `anthropic.claude-…` never match a row either.
- *Hot-reload development:* the spec says to develop in the session's mods folder for hot reload. The build ran entirely in the repo worktree with `claude plugin test`, as instructed.

**Surprises in the code and API**
- *No screen-reader prop on Text:* `Text` and `Box` have no screen-reader text, so AC-06.6's text rides on a blank 1×1 `Svg`'s `alt` just before "Sesh $C", the same pattern the switch uses. A screen reader reads the cost twice: the alt, then the visible text.
- *Event already carries the figures:* `session.measure`'s input already carries `context.tokens` and `cost.usd`, so the mod needs no `$.session.usage()` call.
- *Test helper:* the test kit exposes a found Text's words as `.text`, not `props.children`.
- *No type check here:* there is no `tsc`, `node` or `bun` on the build machine, so the mod was not type-checked. `claude plugin validate` passes, and it checks the `$.state` keys against the contract.

**Decisions the spec left open**
- *Desktop, on, before the first ping:* the estimate shows only in the normal state ("~$X ping · off in N min"). Pinging, failed and waiting keep their spec 005 text, as the measured cost does today.
- *Phone cost line:* on with no ping, the estimate. Off and not idle-stopped, the estimate, or "$A per ping, est." after a ping. Paused with no ping, nothing. Idle-stopped keeps spec 005's text.
- *Phone session cost:* it sits on row 2, at the right, after the status text.
- *Stored model:* `lastModel` is the last main-loop turn's `usage.model`, kept when a turn reports no usage.

**For the next builder**
- *Price table upkeep:* when prices change or a model ships, update `CACHE_READ_PRICES` in `hooks/register.tsx` (the README says so). Row order doesn't matter; T9 relies on that.
- *Width not checked:* nobody has checked the desktop row's width with the session cost and the estimate together (about 780px), or phone row 2 at 375px. The narrow drop order in `screens.md` doesn't place the session cost yet. Check it in the desktop and phone apps, then replace the REGISTER screenshot.
- *Small amounts look free:* `usd()` shows "$0.000" for estimates under $0.0005 (for example, Haiku 5.5 on a short conversation), which reads as free. A later spec could change the format.
