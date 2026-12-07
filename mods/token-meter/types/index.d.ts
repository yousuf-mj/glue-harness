export type Reading = { kind: 'five_hour' | 'seven_day'; percentUsed: number; resetsAt?: string }
// Spec 006: the latest session.measure figures beside the rate-limit readings.
export type Readings = {
  limits: Reading[]
  contextTokens: number | null
  sessionUsd: number | null
  // The main conversation's prompt cache, as the app reports it: when it goes cold, and its lifetime.
  cacheExpiresAt: number | null
  cacheTtl: '5m' | '1h' | null
}
export type KeepWarm = 'off' | 'on' | 'paused'
export type Pings = { count: number; lastUsd: number; totalUsd: number }
export type Warm = {
  mode: KeepWarm
  lastPromptAt: number
  lastRequestAt: number
  isPinging: boolean
  failedAt: number | null
  retryAt: number | null
  isIdleStopped: boolean
  isTurnRunning: boolean
  pings: Pings
  lastModel: string | null
}

declare module 'claude-code' {
  interface PluginState {
    // Shaped: spec 005 kept a plain Reading[] here; a value under another shape reads as the initial one.
    'token-meter': { readings: Shaped<Readings>; warm: Warm; tick: number }
  }
}
