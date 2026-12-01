export type Reading = { kind: 'five_hour' | 'seven_day'; percentUsed: number; resetsAt?: string }
// Spec 006: the latest session.measure figures beside the rate-limit readings.
export type Readings = { limits: Reading[]; contextTokens: number | null; sessionUsd: number | null }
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
    'token-meter': { readings: Readings; warm: Warm; tick: number }
  }
}
