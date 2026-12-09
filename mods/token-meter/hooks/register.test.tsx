import { expect, mock, test } from 'claude-code/testing'

const MIN = 60_000
const T0 = Date.parse('2026-11-27T10:00:00Z')
const GREEN = '#4eb068'
const AMBER = '#f4af41'
const RED = '#ff6870'

const BAND = (surface: 'desktop' | 'mobile' | 'terminal' | 'vscode') =>
  ({
    plugin: 'token-meter',
    surface,
    component: 'AbovePrompt',
    props: {
      hasSurvey: false,
      isCollapsed: false,
      isWorking: false,
      maxRows: 10,
      bodyColumns: 100,
      scroll: { offset: 0, bodyRows: 10 },
      view: {},
      rows: [],
    },
  }) as any

type Fork = { isAnswered: true; text: string; usage: any } | { isAnswered: false; reason: string; [k: string]: unknown }

const OK: Fork = {
  isAnswered: true,
  text: 'ok',
  usage: { input_tokens: 5, output_tokens: 1, cache_read_input_tokens: 9000, cache_creation_input_tokens: 0 },
}

// Stands in for the engine beneath the mod.
const world = ($: any, on: any, opts: { fork?: () => Fork; costPerFork?: number } = {}) => {
  const clock = mock.clock(on, { now: T0 })
  let usd = 0
  const forks: number[] = []
  on('session.start', (_: any, e: any) => ({ cwd: e.cwd }))
  on('session.measure', (_: any, e: any) => ({ changed: e.changed }))
  on('prompt.submit', (_: any, e: any) => ({ text: e.text }))
  on('turn.start', (_: any, e: any) => ({ turnId: e.turnId }))
  on('turn.complete', () => ({ text: '' }))
  on('session.usage', () => ({ value: { startedAt: T0, context: { window: 200000 }, rateLimits: [], cost: { usd } } }))
  on('model.fork', () => {
    forks.push(clock.now())
    const r = (opts.fork ?? (() => OK))()
    if (r.isAnswered) usd += opts.costPerFork ?? 0.003
    return { value: r }
  })
  return { clock, forks }
}

const iso = (ms: number) => new Date(ms).toISOString()
// A reading whose window is `elapsedPct` through, at the clock's time `now`.
const reading = (kind: 'five_hour' | 'seven_day', used: number, elapsedPct: number, now: number) => {
  const w = kind === 'five_hour' ? 300 * MIN : 7 * 24 * 60 * MIN
  return { kind, percentUsed: used, resetsAt: iso(now + w * (1 - elapsedPct / 100)) }
}

const start = async ($: any) => $.session.start({ cwd: '/', surface: 'desktop', isInteractive: true })
const measure = async (
  $: any,
  rateLimits: unknown[],
  more: { tokens?: number; usd?: number; cache?: { expiresAt: number; ttl: '5m' | '1h' } } = {},
) =>
  $.session.measure({
    context: { window: 200000, ...(more.tokens === undefined ? {} : { tokens: more.tokens }) },
    rateLimits,
    ...(more.usd === undefined ? {} : { cost: { usd: more.usd } }),
    ...(more.cache === undefined ? {} : { promptCache: { isWarm: true, ...more.cache } }),
    changed: ['rateLimits'],
  })
const turn = async ($: any, id = 't1', model?: string) => {
  await $.prompt.submit({ text: 'hi', wait: false, origin: { kind: 'composer' } })
  await $.turn.start({ text: 'hi', turnId: id })
  const usage = model ? { usage: { ...OK.usage, model } } : {}
  await $.turn.complete({ answer: 'a', durationMs: 1, isAborted: false, turnId: id, reason: 'answer', ...usage })
}
const look = async ($: any, surface: 'desktop' | 'mobile' | 'terminal' = 'desktop') => $.ui.mount(BAND(surface))
// The toggle's state is spoken from the switch's alt text, just before the button.
const label = async ($: any) => {
  const ui = await look($)
  const sw = (await ui.findAll({ type: 'Svg' })).find((x: any) => String(x.props.alt).startsWith('Keep warm'))
  await ui.unmount()
  return sw?.props.alt
}
const hasText = async ($: any, text: string | RegExp, surface: 'desktop' | 'mobile' | 'terminal' = 'desktop') => {
  const ui = await look($, surface)
  const found = await ui.find({ type: 'Text', text })
  await ui.unmount()
  return found
}
const pressToggle = async ($: any) => {
  const ui = await look($)
  await ui.press({ key: 'keep-warm' })
  await ui.unmount()
}

test('T1 · AC-05.1: ring and % are green, amber, red, and "Limit reached" at 100', async ($, on) => {
  const { clock } = world($, on)
  await start($)
  for (const [used, colour, text] of [
    [42, GREEN, '42%'],
    [78, AMBER, '78%'],
    [93, RED, '93%'],
    [100, RED, 'Limit reached'],
  ] as const) {
    await measure($, [reading('five_hour', used, 50, clock.now()), reading('seven_day', 10, 50, clock.now())])
    const t = await hasText($, text)
    expect(t?.props.color).toBe(colour)
    const ui = await look($)
    const ring = await ui.find({ type: 'Svg' })
    expect(String(ring?.props.source)).toContain(`stroke="${colour}"`)
    await ui.unmount()
  }
  expect(await hasText($, /^Week$/)).toBeDefined()
  expect(await hasText($, /^Wk$/, 'mobile')).toBeDefined()
})

test('T2 · AC-05.2: pace tick, and ▲N only when more than 5 ahead', async ($, on) => {
  const { clock } = world($, on)
  await start($)
  // 5h is 14 ahead (▲14); the week is 3 ahead, inside the 5-point margin (no ▲).
  await measure($, [reading('five_hour', 78, 64, clock.now()), reading('seven_day', 44, 41, clock.now())])
  const ui = await look($)
  const rings = await ui.findAll({ type: 'Svg' })
  expect(String(rings[0].props.source)).toContain('data-pace="64.0"')
  expect(await ui.find({ type: 'Text', text: '▲14' })).toBeDefined()
  expect((await ui.findAll({ type: 'Text', text: /▲/ })).length).toBe(1)
  await ui.unmount()
})

test('T3 · AC-05.3: no reading shows "–", no tick, and a disabled toggle', async ($, on) => {
  world($, on)
  await start($)
  await measure($, [])
  const ui = await look($)
  expect((await ui.findAll({ type: 'Text', text: '–' })).length).toBe(2)
  const ring = await ui.find({ type: 'Svg' })
  expect(String(ring?.props.source)).not.toContain('data-pace')
  expect(await ui.find({ type: 'Text', text: 'Starts after your first reply' })).toBeDefined()
  await ui.press({ key: 'keep-warm' })
  await ui.unmount()
  expect(await label($)).toBe('Keep warm, off')
})

test('T4 · AC-05.4: pings once 30 s before the cache lapses, never mid-turn, off in a new session', async ($, on) => {
  const { clock, forks } = world($, on)
  await start($)
  await measure($, [reading('five_hour', 20, 10, clock.now())])
  await turn($)
  const t0 = clock.now()
  await pressToggle($)
  await clock.advance(4 * MIN + 25_000)
  expect(forks.length).toBe(0)
  await clock.advance(5_000)
  expect(forks).toEqual([t0 + 4 * MIN + 30_000])

  // A turn that is still running holds the ping.
  await $.prompt.submit({ text: 'hi', wait: false, origin: { kind: 'composer' } })
  await $.turn.start({ text: 'hi', turnId: 't2' })
  await clock.advance(10 * MIN)
  expect(forks.length).toBe(1)

  await start($)
  expect(await label($)).toBe('Keep warm, off')
})

test('T4b · AC-05.4: a cache that has already expired is not pinged; the mod waits for the next reply', async ($, on) => {
  const { clock, forks } = world($, on)
  await start($)
  await measure($, [reading('five_hour', 20, 10, clock.now())])
  await turn($)
  await clock.advance(10 * MIN)
  await pressToggle($)
  await clock.advance(10 * MIN)
  expect(forks.length).toBe(0)
  expect(await hasText($, /^waiting for your next reply · off in \d+ min$/)).toBeDefined()
  await turn($, 't2')
  await clock.advance(4 * MIN + 30_000)
  expect(forks.length).toBe(1)
})

test('T5 · AC-05.5: turns off 60 min after the last prompt; a new prompt restarts the hour', async ($, on) => {
  const { clock } = world($, on)
  await start($)
  await measure($, [reading('five_hour', 20, 10, clock.now())])
  await turn($)
  await pressToggle($)
  expect(await hasText($, 'off in 60 min')).toBeDefined()
  // A scheduled prompt is not activity: it does not restart the hour.
  await clock.advance(30 * MIN)
  await $.prompt.submit({ text: 'tick', wait: false, origin: { kind: 'scheduled-trigger' } })
  expect(await label($)).toBe('Keep warm, on, turns off in 30 minutes')
  await clock.advance(20 * MIN)
  await turn($, 't2')
  await clock.advance(11 * MIN)
  expect(await label($)).toBe('Keep warm, on, turns off in 49 minutes')
  await clock.advance(49 * MIN)
  expect(await label($)).toBe('Keep warm, off')
  expect(await hasText($, /^Turned off after 60 min idle · \$\d/)).toBeDefined()
})

test('T6 · AC-05.6: pauses at 95% of the 5-hour window, resumes below, press while paused turns it off', async ($, on) => {
  const { clock, forks } = world($, on)
  await start($)
  await measure($, [reading('five_hour', 50, 10, clock.now())])
  await turn($)
  await pressToggle($)
  await measure($, [reading('five_hour', 95, 90, clock.now())])
  expect(await label($)).toBe('Keep warm, paused at the 5-hour limit')
  expect(await hasText($, 'Paused at 5h limit (95%+)')).toBeDefined()
  await clock.advance(10 * MIN)
  expect(forks.length).toBe(0)
  await measure($, [reading('five_hour', 10, 2, clock.now())])
  expect(await label($)).toMatch(/^Keep warm, on/)
  // Resumed, but the cache went cold during the pause: no ping until the next reply.
  await clock.advance(5 * MIN)
  expect(forks.length).toBe(0)
  await turn($, 't2')
  await clock.advance(4 * MIN + 30_000)
  expect(forks.length).toBe(1)
  await measure($, [reading('five_hour', 96, 90, clock.now())])
  await pressToggle($)
  expect(await label($)).toBe('Keep warm, off')
})

test('T7 · AC-05.7: cost per ping and total; a failed ping retries once, then waits for the next reply', async ($, on) => {
  let isFailing = false
  const { clock, forks } = world($, on, {
    fork: () => (isFailing ? { isAnswered: false, reason: 'api-error', status: 500, error: 'server_error', usage: OK.usage } : OK),
  })
  await start($)
  await measure($, [reading('five_hour', 20, 10, clock.now())])
  await turn($)
  await pressToggle($)
  await clock.advance(4 * MIN + 30_000)
  expect(await hasText($, /^\$0\.003 per ping · \$0\.003 so far, est\. · off in \d+ min$/)).toBeDefined()

  isFailing = true
  await clock.advance(4 * MIN + 30_000)
  expect(forks.length).toBe(2)
  const failed = await hasText($, /^Ping failed · retrying · off in/)
  expect(failed?.props.color).toBe(RED)
  await clock.advance(15_000)
  expect(forks.length).toBe(3)
  expect(await hasText($, /^Ping failed · waiting for your next reply/)).toBeDefined()
  await clock.advance(10 * MIN)
  expect(forks.length).toBe(3)
  isFailing = false
  await turn($, 't2')
  await clock.advance(4 * MIN + 30_000)
  expect(forks.length).toBe(4)
})

test('T7b · AC-05.7: nothing to fork yet means no ping until the next reply', async ($, on) => {
  let isEmpty = true
  const { clock, forks } = world($, on, { fork: () => (isEmpty ? { isAnswered: false, reason: 'nothing-to-fork' } : OK) })
  await start($)
  await measure($, [reading('five_hour', 20, 10, clock.now())])
  await turn($)
  await pressToggle($)
  await clock.advance(4 * MIN + 30_000)
  expect(forks.length).toBe(1)
  await clock.advance(10 * MIN)
  expect(forks.length).toBe(1)
  isEmpty = false
  await turn($, 't2')
  await clock.advance(4 * MIN + 30_000)
  expect(forks.length).toBe(2)
})

test('T8 · AC-05.8: state in the toggle label, sentence alt on rings, one-line terminal text', async ($, on) => {
  const { clock } = world($, on)
  await start($)
  await measure($, [reading('five_hour', 78, 64, clock.now()), reading('seven_day', 34, 41, clock.now())])
  await turn($)
  expect(await label($)).toBe('Keep warm, off')
  await pressToggle($)
  expect(await label($)).toBe('Keep warm, on, turns off in 60 minutes')
  // The button shows "Keep warm" only; the state is never drawn as its visible text.
  const bui = await look($)
  expect((await bui.find({ type: 'Button' }))?.props.label).toBe('Keep warm')
  // The switch is drawn inside the button, so a click on it toggles too.
  expect(JSON.stringify(await bui.find({ type: 'Button' }))).toContain('\u25CF')
  // No strip of its own: the bar takes the band's colour.
  const root = await bui.drawn()
  // (The on-state knob is drawn in that colour as text, so only backgrounds are checked.)
  expect(JSON.stringify(root)).toContain('"backgroundColor"')
  expect(JSON.stringify(root)).not.toMatch(/"backgroundColor":"#181613"/)
  await bui.unmount()
  const ui = await look($)
  const rings = await ui.findAll({ type: 'Svg' })
  expect(rings[0].props.alt).toBe('5-hour window 78% used, 14 points ahead of pace, resets in 1 hour 48 minutes')
  await ui.unmount()
  expect(await hasText($, '5h 78% ▲14 1h48m · wk 34% · warm on $0.000 est.', 'terminal')).toBeDefined()
})

// Opus 5.5 reads its cache at $0.20 per million tokens, so a 5-minute write is 12.5× that, $2.50:
// 200,000 × 2.50 ÷ 1,000,000 = $0.50. (The Opus 5 row, also a prefix of this id, would give
// $1.25: the longest prefix must win.)
const OPUS = 'claude-opus-5-5'

test('T9 · AC-06.1, AC-06.2: before the first ping, the bar shows the estimate from the price table', async ($, on) => {
  const { clock } = world($, on)
  await start($)
  await measure($, [reading('five_hour', 20, 10, clock.now())], { tokens: 200_000 })
  await turn($, 't1', OPUS)
  await pressToggle($)
  expect(await hasText($, '~$0.50 to warm up · off in 60 min')).toBeDefined()
  expect(await hasText($, '~$0.50 to warm up', 'mobile')).toBeDefined()
  await clock.advance(4 * MIN + 30_000)
  expect(await hasText($, /^\$0\.003 per ping · \$0\.003 so far, est\. · off in \d+ min$/)).toBeDefined()
  expect(await hasText($, /about/)).toBeUndefined()
  expect(await hasText($, '$0.003 per ping · $0.003 so far, est.', 'mobile')).toBeDefined()

  // Haiku 5.5 reads its cache at $0.05 per million over 100,000 tokens ($0.01 below):
  // 200,000 × 0.05 × 12.5 ÷ 1,000,000 = $0.125, shown $0.13, not $0.03.
  await start($)
  await measure($, [reading('five_hour', 20, 10, clock.now())], { tokens: 200_000 })
  await turn($, 't2', 'claude-haiku-5-5')
  expect(await hasText($, '~$0.13 to warm up')).toBeDefined()
  // At exactly 100,000 tokens the lower price holds: 100,000 × 0.01 × 12.5 ÷ 1,000,000 = $0.0125.
  await measure($, [reading('five_hour', 20, 10, clock.now())], { tokens: 100_000 })
  expect(await hasText($, '~$0.01 to warm up')).toBeDefined()
})

test('T9b · AC-06.2: on a 1-hour cache the estimate is a 1-hour write, 20× the read price', async ($, on) => {
  const { clock } = world($, on)
  await start($)
  // Opus 5.5 reads at $0.20 per million, so a 1-hour write (2× base input) is 20× that, $4.00:
  // 200,000 × 4.00 ÷ 1,000,000 = $0.80, not the 5-minute $0.50.
  await measure($, [reading('five_hour', 20, 10, clock.now())], {
    tokens: 200_000,
    cache: { expiresAt: clock.now() + 60 * MIN, ttl: '1h' },
  })
  await turn($, 't1', OPUS)
  expect(await hasText($, '~$0.80 to warm up')).toBeDefined()
  // A 5-minute cache keeps the 12.5× figure.
  await measure($, [reading('five_hour', 20, 10, clock.now())], {
    tokens: 200_000,
    cache: { expiresAt: clock.now() + 5 * MIN, ttl: '5m' },
  })
  expect(await hasText($, '~$0.50 to warm up')).toBeDefined()
})

test("T10 · AC-06.3: with keep warm off, the estimate shows before turning it on; then the last ping's cost", async ($, on) => {
  const { clock } = world($, on)
  await start($)
  await measure($, [reading('five_hour', 20, 10, clock.now())], { tokens: 200_000 })
  await turn($, 't1', OPUS)
  expect(await label($)).toBe('Keep warm, off')
  // Desktop: on the right of the toggle, so it follows the "Keep warm" button in the row.
  const ui = await look($)
  const toggleRow = (await ui.findAll({ type: 'Box' })).find((b: any) => b.props.key === 'warm' || b.key === 'warm')
  expect(JSON.stringify(toggleRow ?? {})).toMatch(/Keep warm.*~\$0\.50 to warm up/)
  await ui.unmount()
  expect(await hasText($, '~$0.50 to warm up', 'mobile')).toBeDefined()
  await pressToggle($)
  await clock.advance(4 * MIN + 30_000)
  await pressToggle($)
  expect(await label($)).toBe('Keep warm, off')
  expect(await hasText($, '$0.003 per ping, est.')).toBeDefined()
  expect(await hasText($, '$0.003 per ping, est.', 'mobile')).toBeDefined()
  expect(await hasText($, /about/)).toBeUndefined()
})

test('T11 · AC-06.4: no price row, or no context size, shows "price shown after first ping"', async ($, on) => {
  const { clock } = world($, on)
  await start($)
  await measure($, [reading('five_hour', 20, 10, clock.now())], { tokens: 200_000 })
  await turn($, 't1', 'unknown-model-1')
  expect(await hasText($, 'price shown after first ping')).toBeDefined()
  await pressToggle($)
  expect(await hasText($, 'price shown after first ping · off in 60 min')).toBeDefined()
  expect(await hasText($, 'price shown after first ping', 'mobile')).toBeDefined()

  await start($)
  await measure($, [reading('five_hour', 20, 10, clock.now())])
  await turn($, 't2', OPUS)
  expect(await hasText($, 'price shown after first ping')).toBeDefined()
})

test('T12 · AC-06.5, AC-06.6: session cost on, off and paused, updates, hides without a cost, alt and terminal text', async ($, on) => {
  const { clock } = world($, on)
  await start($)
  const limits = (used: number) => [reading('five_hour', used, 64, clock.now()), reading('seven_day', 34, 41, clock.now())]
  await measure($, limits(20), { tokens: 200_000, usd: 1.24 })
  await turn($, 't1', OPUS)
  const shows = async (text: string) => {
    expect(await hasText($, text)).toBeDefined()
    expect(await hasText($, text, 'mobile')).toBeDefined()
  }
  await shows('Sesh $1.24')
  await pressToggle($)
  await shows('Sesh $1.24')
  await measure($, limits(96), { tokens: 200_000, usd: 1.24 })
  expect(await label($)).toBe('Keep warm, paused at the 5-hour limit')
  await shows('Sesh $1.24')
  // AC-06.2 and AC-06.3 leave the paused state without an estimate.
  expect(await hasText($, / ping|warm up/)).toBeUndefined()
  expect(await hasText($, / ping|warm up/, 'mobile')).toBeUndefined()

  await measure($, limits(20), { tokens: 200_000, usd: 1.3 })
  await shows('Sesh $1.30')
  // On the desktop it sits after the Week gauge, before the keep-warm text.
  const ui = await look($)
  const texts: string[] = (await ui.findAll({ type: 'Text' })).map((t: any) => t.text)
  const at = texts.indexOf('Sesh $1.30')
  expect(at).toBeGreaterThan(texts.indexOf('Week'))
  expect(at).toBeLessThan(texts.findIndex(t => /warm up/.test(t)))
  const svgs = await ui.findAll({ type: 'Svg' })
  expect(svgs.some((x: any) => x.props.alt === 'Session cost so far, about $1.30, estimate')).toBe(true)
  await ui.unmount()
  expect(await hasText($, /^5h 20% 1h48m · wk 34% · warm on \$0\.000 est\. · session \$1\.30 est\.$/, 'terminal')).toBeDefined()

  await measure($, limits(20), { tokens: 200_000 })
  expect(await hasText($, /^Sesh/)).toBeUndefined()
  expect(await hasText($, /^Sesh/, 'mobile')).toBeUndefined()
  expect(await hasText($, /session/, 'terminal')).toBeUndefined()
})

// The desktop app presses a Button by the handle of the drawing it last received, and every
// change to the tree hands out new handles. If the bar changes on each 5 s tick, a click names
// a handle the engine has already dropped and does nothing, so the drawing must hold still.
test('T13 · AC-05.4: the desktop bar holds still between ticks, so the Keep warm handle stays valid', async ($, on) => {
  const { clock } = world($, on)
  await start($)
  await measure($, [reading('five_hour', 42, 50, clock.now()), reading('seven_day', 10, 50, clock.now())])
  await turn($)
  const drawing = async () => {
    const ui = await look($)
    const svgs = (await ui.findAll({ type: 'Svg' })).map((x: any) => x.props.source)
    const texts = (await ui.findAll({ type: 'Text' })).map((x: any) => JSON.stringify(x.props))
    await ui.unmount()
    return JSON.stringify([svgs, texts])
  }
  const first = await drawing()
  for (let i = 0; i < 5; i++) {
    await clock.advance(5_000)
    expect(await drawing()).toBe(first)
  }
  await pressToggle($)
  expect(await label($)).toBe('Keep warm, on, turns off in 60 minutes')
})

test('Cache cold countdown: from the app\'s expiry, 1-hour and 5-minute caches, then cold', async ($, on) => {
  const { clock } = world($, on)
  await start($)
  const limits = [reading('five_hour', 20, 10, clock.now())]
  await measure($, limits)
  // Nothing cached yet: no countdown.
  expect(await hasText($, /^Cold in|^Cache cold/)).toBeUndefined()

  await measure($, limits, { cache: { expiresAt: clock.now() + 60 * MIN, ttl: '1h' } })
  expect(await hasText($, 'Cold in 1h 00m')).toBeDefined()
  expect(await hasText($, 'Cold in 1h 00m', 'mobile')).toBeDefined()
  const ui = await look($)
  const svgs = await ui.findAll({ type: 'Svg' })
  expect(svgs.some((x: any) => x.props.alt === 'Prompt cache warm, goes cold in 1 hour, 1-hour cache')).toBe(true)
  await ui.unmount()
  await clock.advance(8 * MIN)
  expect(await hasText($, 'Cold in 52m')).toBeDefined()
  expect(await hasText($, /· cold in 52m$/, 'terminal')).toBeDefined()

  await measure($, limits, { cache: { expiresAt: clock.now() + 5 * MIN, ttl: '5m' } })
  expect(await hasText($, 'Cold in 5m')).toBeDefined()
  await clock.advance(5 * MIN)
  expect(await hasText($, 'Cache cold')).toBeDefined()
})

test('Keep warm on a 1-hour cache: no ping at 5 minutes, one 30 s before the hour, countdown moves on', async ($, on) => {
  const { clock, forks } = world($, on)
  await start($)
  const limits = [reading('five_hour', 20, 10, clock.now())]
  await measure($, limits)
  await turn($)
  await measure($, limits, { cache: { expiresAt: clock.now() + 60 * MIN, ttl: '1h' } })
  await pressToggle($)
  await clock.advance(10 * MIN)
  expect(forks.length).toBe(0)
  expect(await hasText($, /waiting for your next reply/)).toBeUndefined()
  expect(await hasText($, 'Cold in 50m')).toBeDefined()
  await clock.advance(49 * MIN + 30_000)
  expect(forks.length).toBe(1)
  expect(forks[0]).toBe(T0 + 59 * MIN + 30_000)
  // The ping refreshed the cache for another hour, even before the app's next figure.
  expect(await hasText($, 'Cold in 1h 00m')).toBeDefined()
  await clock.advance(10 * MIN)
  expect(forks.length).toBe(1)
})

test('T14 · AC-06.8: the switch is a text pill with end caps and the knob at the left or right', async ($, on) => {
  const { clock } = world($, on)
  await start($)
  await measure($, [reading('five_hour', 20, 10, clock.now())])
  await turn($)
  const pill = async () => {
    const ui = await look($)
    const json = JSON.stringify(await ui.find({ type: 'Button' }))
    await ui.unmount()
    return json
  }
  const off = await pill()
  expect(off).toContain('\u25D6')
  expect(off).toContain('\u25D7')
  expect(off).toContain('\u25CF   ')
  await pressToggle($)
  const onJson = await pill()
  expect(onJson).toContain('   \u25CF')
  expect(onJson).not.toContain('\u25CF   ')
})

test('T15 · AC-06.9: the cold time has a drain ring: green, amber, red, then empty and grey', async ($, on) => {
  const { clock } = world($, on)
  await start($)
  const limits = [reading('five_hour', 20, 10, clock.now())]
  const ring = async (surface: 'desktop' | 'mobile' = 'desktop') => {
    const ui = await look($, surface)
    const svgs = await ui.findAll({ type: 'Svg' })
    await ui.unmount()
    return svgs.find((x: any) => /cache/i.test(String(x.props.alt)))
  }
  await measure($, limits, { cache: { expiresAt: clock.now() + 52 * MIN, ttl: '1h' } })
  const green = await ring()
  expect(green.props.source).toContain(GREEN)
  expect(green.props.source).toMatch(/stroke-dasharray="\d+\.\d+ \d+\.\d+"/)
  expect(await ring('mobile')).toBeDefined()
  await measure($, limits, { cache: { expiresAt: clock.now() + 30 * MIN, ttl: '1h' } })
  expect((await ring()).props.source).toContain(AMBER)
  await measure($, limits, { cache: { expiresAt: clock.now() + 5 * MIN, ttl: '1h' } })
  expect((await ring()).props.source).toContain(RED)
  // A 5-minute cache with 4 of 5 minutes left is 80%: green.
  await measure($, limits, { cache: { expiresAt: clock.now() + 4 * MIN, ttl: '5m' } })
  expect((await ring()).props.source).toContain(GREEN)
  await clock.advance(5 * MIN)
  const cold = await ring()
  expect(cold.props.source).not.toContain(GREEN)
  expect(cold.props.source).not.toContain('stroke-dasharray')
  expect(cold.props.alt).toBe('Prompt cache cold: the next message rewrites it')
})
