import { atom, read, update } from 'claude-code'
import type { Register } from 'claude-code'

import type { Reading, Readings, Warm } from '../types'

// Spec 005 · Token meter mod; spec 006 · ping estimate and session cost.
// Design: docs/designs/token-meter-ui/design-system.md

const T = {
  bg: '#181613',
  track: '#373532',
  text: '#f3f1ee',
  muted: '#aeaaa5',
  normal: '#4eb068',
  warning: '#f4af41',
  danger: '#ff6870',
  tick: '#f9f8f6',
  toggleOn: '#c1bdb8',
  toggleOff: '#44423f',
  togglePaused: '#78746f',
  knobOn: '#181613',
  knobOff: '#ffffff',
}

const MIN = 60_000
const WINDOW_MS = { five_hour: 300 * MIN, seven_day: 7 * 24 * 60 * MIN }
const CACHE_MS = 5 * MIN // used until the app reports the cache's lifetime (spec 005 fallback)
const CACHE_1H_MS = 60 * MIN
const PING_LEAD_MS = 30_000
const IDLE_STOP_MS = 60 * MIN
const RETRY_MS = 15_000 // inside the 30 s lead, so a retry still finds the cache warm
const PAUSE_AT = 95
const TICK_MS = 5_000
const PERSON_ORIGINS = new Set(['composer', 'bridge', 'sdk'])
const PING_PROMPT =
  'Keep-alive ping from the token meter mod. You have no tools. Reply with the single word: ok'

const FRESH: Warm = {
  mode: 'off',
  lastPromptAt: 0,
  lastRequestAt: 0,
  isPinging: false,
  failedAt: null,
  retryAt: null,
  isIdleStopped: false,
  isTurnRunning: false,
  pings: { count: 0, lastUsd: 0, totalUsd: 0 },
  lastModel: null,
}
const NO_READINGS: Readings = { limits: [], contextTokens: null, sessionUsd: null, cacheExpiresAt: null, cacheTtl: null }

const readings = atom({ plugin: 'token-meter', key: 'readings' } as const, NO_READINGS, { shape: 'readings-3' })
const warm = atom({ plugin: 'token-meter', key: 'warm' } as const, FRESH)
const tick = atom({ plugin: 'token-meter', key: 'tick' } as const, 0)

type Gauge = {
  kind: Reading['kind']
  pct: number | null
  pace: number | null
  resetsInMs: number | null
  resetsAt: Date | null
}

export const gaugeOf = (kind: Reading['kind'], all: Reading[], now: number): Gauge => {
  const r = all.find(x => x.kind === kind)
  if (!r) return { kind, pct: null, pace: null, resetsInMs: null, resetsAt: null }
  const at = r.resetsAt ? Date.parse(r.resetsAt) : NaN
  if (Number.isNaN(at)) return { kind, pct: r.percentUsed, pace: null, resetsInMs: null, resetsAt: null }
  const left = Math.max(0, at - now)
  const pace = Math.min(100, Math.max(0, ((WINDOW_MS[kind] - left) / WINDOW_MS[kind]) * 100))
  return { kind, pct: r.percentUsed, pace, resetsInMs: left, resetsAt: new Date(at) }
}

export const colourOf = (pct: number | null) =>
  pct === null || pct < 70 ? T.normal : pct < 90 ? T.warning : T.danger

export const aheadOf = (g: Gauge) =>
  g.pct !== null && g.pace !== null && g.pct - g.pace > 5 ? Math.round(g.pct - g.pace) : null

const DAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
const pad = (n: number) => String(n).padStart(2, '0')

export const resetText = (g: Gauge, isShort = false) => {
  if (g.resetsInMs === null || g.resetsAt === null) return ''
  if (g.resetsInMs < 24 * 60 * MIN) {
    const m = Math.ceil(g.resetsInMs / MIN)
    return m >= 60 ? `${Math.floor(m / 60)}h ${pad(m % 60)}m` : `${m}m`
  }
  const day = DAYS[g.resetsAt.getDay()] ?? ''
  return isShort ? day : `${day} ${pad(g.resetsAt.getHours())}:${pad(g.resetsAt.getMinutes())}`
}

const spoken = (ms: number) => {
  const m = Math.ceil(ms / MIN)
  const h = Math.floor(m / 60)
  const parts = [h ? `${h} hour${h === 1 ? '' : 's'}` : '', m % 60 ? `${m % 60} minute${m % 60 === 1 ? '' : 's'}` : '']
  return parts.filter(Boolean).join(' ') || '0 minutes'
}

export const altOf = (g: Gauge) => {
  const name = g.kind === 'five_hour' ? '5-hour window' : 'Weekly window'
  if (g.pct === null) return `${name}: no reading yet`
  const a = aheadOf(g)
  const pace = a === null ? 'on pace' : `${a} points ahead of pace`
  const reset = g.resetsInMs === null ? '' : `, resets in ${spoken(g.resetsInMs)}`
  return `${name} ${g.pct}% used, ${pace}${reset}`
}

export const ringSvg = (g: Gauge, size: number) => {
  const sw = 3
  const r = (size - sw) / 2
  const c = 2 * Math.PI * r
  const cx = size / 2
  let s = `<svg xmlns="http://www.w3.org/2000/svg" width="${size}" height="${size}" viewBox="0 0 ${size} ${size}">`
  s += `<circle cx="${cx}" cy="${cx}" r="${r}" fill="none" stroke="${T.track}" stroke-width="${sw}"/>`
  if (g.pct) {
    const len = (c * Math.min(g.pct, 100)) / 100
    s += `<circle cx="${cx}" cy="${cx}" r="${r}" fill="none" stroke="${colourOf(g.pct)}" stroke-width="${sw}" stroke-linecap="round" stroke-dasharray="${len.toFixed(2)} ${c.toFixed(2)}" transform="rotate(-90 ${cx} ${cx})"/>`
  }
  // Whole percent only: an exact tick moves on every 5 s redraw, and each change hands the
  // Keep warm button a new press handle, so a desktop click on the drawing it holds is ignored.
  const pace = g.pace === null ? null : Math.round(g.pace)
  if (pace !== null) {
    const a = ((pace * 3.6 - 90) * Math.PI) / 180
    const p = (d: number) => [(cx + (r + d) * Math.cos(a)).toFixed(2), (cx + (r + d) * Math.sin(a)).toFixed(2)]
    const [x1, y1] = p(-sw)
    const [x2, y2] = p(sw)
    const line = (stroke: string, w: number) =>
      `<line data-pace="${pace.toFixed(1)}" x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke="${stroke}" stroke-width="${w}" stroke-linecap="round"/>`
    s += line(T.bg, 4.5) + line(T.tick, 1.5)
  }
  return s + '</svg>'
}

// The switch is a text pill inside the Keep warm Button, so a click on it toggles too: a Button
// holds only text, never an Svg. Rounded caps in the track colour, four cells of track holding
// the knob on the left (off) or right (on, paused).
export const switchText = (w: Warm, isDisabled: boolean) => {
  const isOn = w.mode !== 'off'
  const track = w.mode === 'on' ? T.toggleOn : w.mode === 'paused' ? T.togglePaused : T.toggleOff
  const knob = isOn ? T.knobOn : T.knobOff
  return {
    text: isOn ? '   \u25CF' : '\u25CF   ',
    color: knob,
    backgroundColor: track,
    capColor: track,
    dimColor: isDisabled || w.isPinging,
  }
}

export const usd = (x: number) => `$${x < 0.01 ? x.toFixed(3) : x.toFixed(2)}`
const offIn = (w: Warm, now: number) => Math.max(1, Math.ceil((w.lastPromptAt + IDLE_STOP_MS - now) / MIN))

// AC-06.1 · Cache-read ("cache hits and refreshes") prices in US dollars per million tokens,
// copied from https://platform.claude.com/docs/en/about-claude/pricing on 2026-12-01.
// Current Opus, Sonnet and Haiku models; retired models, Fable and Mythos have no row, and nor do
// provider-prefixed ids such as Bedrock's "anthropic.claude-…" (the provider sets those prices).
// Prices differ by model version, so each version has its own row. A model id matches a row
// when it starts with the row's prefix; the longest matching prefix wins ("claude-opus-5-5"
// over "claude-opus-5"), whatever the rows' order. Haiku 5.5 costs more for prompts over
// 100,000 tokens. Update this table when Anthropic's prices change.
export const CACHE_READ_PRICES: { prefix: string; usdPerMTok: number; over100kUsdPerMTok?: number }[] = [
  { prefix: 'claude-opus-5', usdPerMTok: 0.5 },
  { prefix: 'claude-opus-5-5', usdPerMTok: 0.2 },
  { prefix: 'claude-opus-4-8', usdPerMTok: 0.5 },
  { prefix: 'claude-opus-4-7', usdPerMTok: 0.5 },
  { prefix: 'claude-opus-4-6', usdPerMTok: 0.5 },
  { prefix: 'claude-opus-4-5', usdPerMTok: 0.5 },
  { prefix: 'claude-sonnet-5', usdPerMTok: 0.2 },
  { prefix: 'claude-sonnet-5-5', usdPerMTok: 0.1 },
  { prefix: 'claude-sonnet-4-6', usdPerMTok: 0.3 },
  { prefix: 'claude-haiku-5-5', usdPerMTok: 0.01, over100kUsdPerMTok: 0.05 },
  { prefix: 'claude-haiku-4-5', usdPerMTok: 0.1 },
]

// What warming the cache costs: writing the whole conversation into the cache.
// Anthropic prices a cache read at 0.1× base input, a 5-minute write at 1.25× and a
// 1-hour write at 2×, so a write is 12.5× (5 minutes) or 20× (1 hour) the cache-read price.
const CACHE_WRITE_PER_READ = { '5m': 12.5, '1h': 20 }

// AC-06.2 · The warm-up estimate: the conversation written into the cache.
// null when the model has no row or the conversation size is not known yet (AC-06.4).
export const warmUpEstimate = (model: string | null, tokens: number | null, ttl: '5m' | '1h' | null = null) => {
  if (model === null || tokens === null) return null
  const row = CACHE_READ_PRICES.filter(r => model.startsWith(r.prefix)).sort(
    (a, b) => b.prefix.length - a.prefix.length,
  )[0]
  if (!row) return null
  const price = tokens > 100_000 && row.over100kUsdPerMTok !== undefined ? row.over100kUsdPerMTok : row.usdPerMTok
  return (tokens * price * CACHE_WRITE_PER_READ[ttl === '1h' ? '1h' : '5m']) / 1_000_000
}

// The cost text before any ping is answered (AC-06.2, AC-06.4), or, while off, the last
// answered ping's (AC-06.3). While on with a ping answered, AC-05.7's text is used instead.
export const costText = (w: Warm, rd: Readings) => {
  if (w.pings.count > 0) return `${usd(w.pings.lastUsd)} per ping, est.`
  const x = warmUpEstimate(w.lastModel ?? null, rd.contextTokens, rd.cacheTtl)
  return x === null ? 'price shown after first ping' : `~${usd(x)} to warm up`
}

export const warmText = (w: Warm, now: number, hasReading: boolean, rd: Readings, isShort = false) => {
  if (!hasReading) return { text: 'Starts after your first reply', isError: false }
  if (w.mode === 'paused') return { text: isShort ? 'Paused' : 'Paused at 5h limit (95%+)', isError: false }
  if (w.mode === 'off') {
    return w.isIdleStopped
      ? { text: `Turned off after 60 min idle · ${usd(w.pings.totalUsd)} est.`, isError: false }
      : { text: isShort ? '' : costText(w, rd), isError: false }
  }
  const off = `off in ${offIn(w, now)} min`
  if (w.isPinging) return { text: isShort ? 'pinging…' : `pinging… · ${off}`, isError: false }
  if (w.failedAt !== null) {
    const more = w.retryAt !== null ? 'retrying' : 'waiting for your next reply'
    return { text: isShort ? 'Ping failed' : `Ping failed · ${more} · ${off}`, isError: true }
  }
  if (isCold(w, rd, now)) return { text: isShort ? '' : `waiting for your next reply · ${off}`, isError: false }
  if (isShort) return { text: '', isError: false }
  if (w.pings.count === 0) return { text: `${costText(w, rd)} · ${off}`, isError: false }
  return { text: `${usd(w.pings.lastUsd)} per ping · ${usd(w.pings.totalUsd)} so far, est. · ${off}`, isError: false }
}

// The phone's cost line (AC-05.7, AC-06.2 to AC-06.4); '' draws no line.
export const phoneCostText = (w: Warm, hasReading: boolean, rd: Readings) => {
  if (!hasReading) return ''
  if (w.mode === 'off') {
    if (w.isIdleStopped) return w.pings.count > 0 ? `${usd(w.pings.totalUsd)} est. this session` : ''
    return costText(w, rd)
  }
  if (w.pings.count > 0) return `${usd(w.pings.lastUsd)} per ping · ${usd(w.pings.totalUsd)} so far, est.`
  return w.mode === 'on' ? costText(w, rd) : ''
}

// AC-06.5, AC-06.6 · The session's cost, or null when the host keeps no cost ledger.
export const sessionText = (rd: Readings) => (rd.sessionUsd === null ? null : `Sesh ${usd(rd.sessionUsd)}`)
export const sessionAlt = (c: number) => `Session cost so far, about ${usd(c)}, estimate`
// Text has no screen-reader text of its own, so an empty Svg carries it (the session cost, the switch).
const BLANK_SVG = '<svg xmlns="http://www.w3.org/2000/svg" width="1" height="1" viewBox="0 0 1 1"></svg>'

// When the main conversation's cache goes cold, from the app's own figure: 1 hour on a
// subscription, 5 minutes on API credits. null before anything is cached.
export const coldText = (w: Warm, rd: Readings, now: number) => {
  if (rd.cacheExpiresAt === null) return null
  const left = Math.max(rd.cacheExpiresAt, expiryOf(w, rd)) - now
  if (left <= 0) return { text: 'Cache cold', alt: 'Prompt cache cold: the next message rewrites it', pct: 0 }
  const m = Math.ceil(left / MIN)
  const short = m >= 60 ? `${Math.floor(m / 60)}h ${pad(m % 60)}m` : `${m}m`
  const life = rd.cacheTtl === '1h' ? ', 1-hour cache' : rd.cacheTtl === '5m' ? ', 5-minute cache' : ''
  const pct = Math.round(Math.min(1, left / (rd.cacheTtl === '1h' ? CACHE_1H_MS : CACHE_MS)) * 100)
  return { text: `Cold in ${short}`, alt: `Prompt cache warm, goes cold in ${spoken(left)}${life}`, pct }
}

// AC-06.9 · A ring that drains with the cache's remaining life: green above 50%, amber from 10%, red below.
export const coldRingSvg = (pct: number, size: number) => {
  const sw = 3
  const r = (size - sw) / 2
  const c = 2 * Math.PI * r
  const cx = size / 2
  const col = pct > 50 ? T.normal : pct >= 10 ? T.warning : T.danger
  let s = `<svg xmlns="http://www.w3.org/2000/svg" width="${size}" height="${size}" viewBox="0 0 ${size} ${size}">`
  s += `<circle cx="${cx}" cy="${cx}" r="${r}" fill="none" stroke="${T.track}" stroke-width="${sw}"/>`
  if (pct > 0) {
    const len = (c * pct) / 100
    s += `<circle cx="${cx}" cy="${cx}" r="${r}" fill="none" stroke="${col}" stroke-width="${sw}" stroke-linecap="round" stroke-dasharray="${len.toFixed(2)} ${c.toFixed(2)}" transform="rotate(-90 ${cx} ${cx})"/>`
  }
  return s + '</svg>'
}

export const labelOf = (w: Warm, now: number) =>
  w.mode === 'on'
    ? `Keep warm, on, turns off in ${offIn(w, now)} minutes`
    : w.mode === 'paused'
      ? 'Keep warm, paused at the 5-hour limit'
      : 'Keep warm, off'

// The cache is cold once its lifetime has passed, or when there is nothing to keep warm yet.
// Pinging a cold cache rewrites the whole conversation, so the mod waits for the next reply instead.
// When the cache goes cold: the later of the app's own figure and the last request (turn or
// ping) plus the reported lifetime (1 hour on a subscription, 5 minutes on API credits; 5 minutes
// until the app says). The app's figure may not count a ping yet, so the ping's own time counts too.
// 0 when there is nothing to keep warm yet.
export const expiryOf = (w: Warm, rd: Readings) => {
  if (w.lastRequestAt === 0) return 0
  const ttl = rd.cacheTtl === '1h' ? CACHE_1H_MS : CACHE_MS
  return Math.max(w.lastRequestAt + ttl, rd.cacheExpiresAt ?? 0)
}
export const isCold = (w: Warm, rd: Readings, now: number) => now >= expiryOf(w, rd)

const fiveHour = (all: Reading[]) => all.find(r => r.kind === 'five_hour')?.percentUsed ?? null

let timer: { cancel: () => void } | null = null

// A hot reload stops the interval but keeps $.state, so any hook may restart it.
function ensureTimer($: any) {
  if (!timer) timer = $.clock.every(TICK_MS, () => void check($))
}

async function ping($: any, isRetry: boolean) {
  await update($, warm, (w: Warm) => ({ ...w, isPinging: true, retryAt: isRetry ? null : w.retryAt }))
  const before = (await $.session.usage()).cost?.usd ?? 0
  const r = await $.model.fork({ prompt: PING_PROMPT })
  const now = await $.clock.now()
  if (r.isAnswered) {
    const after = (await $.session.usage()).cost?.usd ?? before
    const cost = Math.max(0, after - before)
    await update($, warm, (w: Warm) => ({
      ...w,
      isPinging: false,
      lastRequestAt: now,
      failedAt: null,
      retryAt: null,
      pings: { count: w.pings.count + 1, lastUsd: cost, totalUsd: w.pings.totalUsd + cost },
    }))
  } else if (r.reason === 'nothing-to-fork') {
    await update($, warm, (w: Warm) => ({ ...w, isPinging: false, lastRequestAt: 0 }))
  } else {
    // First failure: one retry. Failed retry: stop and wait for the next reply.
    await update($, warm, (w: Warm) => ({
      ...w,
      isPinging: false,
      failedAt: now,
      retryAt: isRetry ? null : now + RETRY_MS,
    }))
  }
}

async function check($: any) {
  const now = await $.clock.now()
  const w = await read($, warm)
  await update($, tick, (n: number) => n + 1)
  if (w.mode === 'off' || w.isPinging) return
  if (now >= w.lastPromptAt + IDLE_STOP_MS) {
    await update($, warm, (x: Warm): Warm => ({ ...x, mode: 'off', isIdleStopped: true, failedAt: null, retryAt: null }))
    return
  }
  const rd = await read($, readings)
  if (w.mode !== 'on' || w.isTurnRunning || isCold(w, rd, now)) return
  if (w.retryAt !== null) return now >= w.retryAt ? ping($, true) : undefined
  if (w.failedAt === null && now >= expiryOf(w, rd) - PING_LEAD_MS) return ping($, false)
}

async function flipWarm($: any) {
  const all = (await read($, readings)).limits
  if (all.length === 0) return
  const t = await $.clock.now()
  await update($, warm, (x: Warm): Warm => {
    if (x.mode !== 'off') return { ...x, mode: 'off', failedAt: null, retryAt: null }
    const f = fiveHour(all)
    return {
      ...x,
      mode: f !== null && f >= PAUSE_AT ? 'paused' : 'on',
      lastPromptAt: Math.max(x.lastPromptAt, t),
      isIdleStopped: false,
    }
  })
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    timer?.cancel()
    timer = null
    await update($, warm, () => FRESH)
    await update($, readings, () => NO_READINGS)
    ensureTimer($)
    return next(e)
  })

  on('session.measure', async ($, e, next) => {
    const all = e.rateLimits
      .filter(r => r.kind === 'five_hour' || r.kind === 'seven_day')
      .map(r => ({ kind: r.kind as Reading['kind'], percentUsed: r.percentUsed, resetsAt: r.resetsAt }))
    ensureTimer($)
    await update($, readings, () => ({
      limits: all,
      contextTokens: e.context.tokens ?? null,
      sessionUsd: e.cost?.usd ?? null,
      cacheExpiresAt: e.promptCache?.expiresAt ?? null,
      cacheTtl: e.promptCache?.ttl ?? null,
    }))
    const five = fiveHour(all)
    await update($, warm, (w: Warm): Warm =>
      w.mode === 'on' && five !== null && five >= PAUSE_AT
        ? { ...w, mode: 'paused' }
        : w.mode === 'paused' && (five === null || five < PAUSE_AT)
          ? { ...w, mode: 'on' }
          : w,
    )
    return next(e)
  })

  // Only a person's own message counts as activity, not a scheduled or relayed prompt.
  on('prompt.submit', async ($, e, next) => {
    if (e.isMeta || !PERSON_ORIGINS.has(e.origin.kind)) return next(e)
    const now = await $.clock.now()
    await update($, warm, w => ({ ...w, lastPromptAt: now, isIdleStopped: false }))
    return next(e)
  })

  on('turn.start', async ($, e, next) => {
    if (!e.agentId) await update($, warm, (w: Warm) => ({ ...w, isTurnRunning: true }))
    return next(e)
  })

  on('turn.complete', async ($, e, next) => {
    if (!e.agentId) {
      const now = await $.clock.now()
      await update($, warm, (w: Warm) => ({
        ...w,
        isTurnRunning: false,
        lastRequestAt: now,
        failedAt: null,
        retryAt: null,
        // The model of the turn's last response, for the ping estimate (spec 006).
        lastModel: e.usage?.model ?? w.lastModel ?? null,
      }))
    }
    return next(e)
  })

  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    if (e.props.hasSurvey) return next(e)
    await read($, tick)
    const now = await $.clock.now()
    const rd = await read($, readings)
    const w = await read($, warm)
    const five = gaugeOf('five_hour', rd.limits, now)
    const week = gaugeOf('seven_day', rd.limits, now)
    const session = sessionText(rd)
    const hasReading = five.pct !== null || week.pct !== null
    const els = $.ui.resolve(e) as any
    const { Box, Text, Button } = els

    ensureTimer($)
    const press = () => flipWarm($)

    if (e.surface === 'terminal' || !els.Svg) {
      const part = (label: string, g: Gauge) => {
        if (g.pct === null) return `${label} –`
        const a = aheadOf(g)
        const rs = g.kind === 'five_hour' ? resetText(g).replace(' ', '') : ''
        return [label, `${g.pct}%`, a === null ? '' : `▲${a}`, rs].filter(Boolean).join(' ')
      }
      const warmPart =
        w.mode === 'on' ? `warm on ${usd(w.pings.totalUsd)} est.` : w.mode === 'paused' ? 'warm paused' : 'warm off'
      const sessionPart = rd.sessionUsd === null ? '' : ` · session ${usd(rd.sessionUsd)} est.`
      const c = coldText(w, rd, now)
      const coldPart = c === null ? '' : ` · ${c.text.toLowerCase()}`
      return (
        <Box>
          <Text>{`${part('5h', five)} · ${part('wk', week)} · ${warmPart}${sessionPart}${coldPart}`}</Text>
          <Button key="keep-warm" label={labelOf(w, now)} onPress={press} />
        </Box>
      )
    }

    const { Svg } = els
    const isPhone = e.surface === 'mobile'
    const ringSize = isPhone ? 24 : 20

    const gauge = (g: Gauge, label: string, isShortReset: boolean) => {
      const col = colourOf(g.pct)
      const a = aheadOf(g)
      const value = g.pct === null ? '–' : g.pct >= 100 ? (isPhone ? 'Limit' : 'Limit reached') : `${g.pct}%`
      const strong = g.pct !== null && g.pct >= 70
      return (
        <Box key={g.kind} flexDirection="row" alignItems="center" gap={1}>
          <Svg source={ringSvg(g, ringSize)} alt={altOf(g)} width={ringSize} height={ringSize} />
          <Text color={T.muted}>{label}</Text>
          <Text color={g.pct === null ? T.muted : col} weight={strong ? 'semibold' : 'medium'} tabular>
            {value}
          </Text>
          {a === null || g.pct === null || g.pct >= 100 ? null : (
            <Text color={col} weight="medium" tabular>{`▲${a}`}</Text>
          )}
          {g.pct === null ? null : <Text color={T.muted} tabular>{resetText(g, isShortReset)}</Text>}
        </Box>
      )
    }

    const sessionCost =
      session === null || rd.sessionUsd === null ? null : (
        <Box key="session" flexDirection="row" alignItems="center">
          <Svg source={BLANK_SVG} alt={sessionAlt(rd.sessionUsd)} width={1} height={1} />
          <Text color={T.muted} tabular>
            {session}
          </Text>
        </Box>
      )

    const coldNow = coldText(w, rd, now)
    const cold =
      coldNow === null ? null : (
        <Box key="cold" flexDirection="row" alignItems="center">
          <Svg source={coldRingSvg(coldNow.pct, 16)} alt={coldNow.alt} width={16} height={16} />
          <Text color={T.muted} tabular>
            {' ' + coldNow.text}
          </Text>
        </Box>
      )

    const status = warmText(w, now, hasReading, rd, isPhone)
    const sw = switchText(w, !hasReading)
    const toggle = (
      <Box key="warm" flexDirection="row" alignItems="center" gap={1}>
        {/* The state is spoken from this alt text, just before the button. */}
        <Svg source={BLANK_SVG} alt={labelOf(w, now)} width={1} height={1} />
        <Button key="keep-warm" plain label="Keep warm" onPress={press}>
          <Text mono color={sw.capColor} dimColor={sw.dimColor}>
            {'\u25D6'}
          </Text>
          <Text mono color={sw.color} backgroundColor={sw.backgroundColor} dimColor={sw.dimColor}>
            {sw.text}
          </Text>
          <Text mono color={sw.capColor} dimColor={sw.dimColor}>
            {'\u25D7'}
          </Text>
          <Text>{' Keep warm'}</Text>
        </Button>
        {status.text ? <Text color={status.isError ? T.danger : T.muted}>{status.text}</Text> : null}
      </Box>
    )

    if (isPhone) {
      const right =
        w.mode === 'on'
          ? w.failedAt !== null
            ? w.retryAt !== null
              ? 'retrying'
              : 'waits for reply'
            : `off in ${offIn(w, now)} min`
          : w.mode === 'paused'
            ? 'at 5h limit'
            : w.isIdleStopped
              ? 'Off after 60 min idle'
              : ''
      const tight = aheadOf(five) !== null && aheadOf(week) !== null
      const costLine = phoneCostText(w, hasReading, rd)
      return (
        <Box flexDirection="column" paddingX={1}>
          <Box flexDirection="row" justifyContent="space-between" alignItems="center">
            {gauge(five, '5h', false)}
            {gauge(week, 'Wk', tight)}
          </Box>
          <Box flexDirection="row" justifyContent="space-between" alignItems="center" minHeight={2}>
            {toggle}
            <Box flexDirection="row" alignItems="center" gap={2}>
              {right ? <Text color={T.muted}>{right}</Text> : null}
              {cold}
              {sessionCost}
            </Box>
          </Box>
          {costLine ? <Text color={T.muted}>{costLine}</Text> : null}
        </Box>
      )
    }

    return (
      <Box flexDirection="row" alignItems="center" gap={2} paddingX={1}>
        {gauge(five, '5h', false)}
        {gauge(week, 'Week', false)}
        {sessionCost}
        {cold}
        <Box flexGrow={1} />
        {toggle}
      </Box>
    )
  })
}
