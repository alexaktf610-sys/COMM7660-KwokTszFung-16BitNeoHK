// One place for how slow THIS run's machine is — measured at boot, not assumed.
//
// Across the CI runs on 11-12 Nov the game clock ran at 0.29x on one runner and 0.04x on the
// next: a 7x spread on the same image, because the pool is contended and the build is a
// software-rendered voxel scene. A fixed budget cannot cover that. Sizing for 0.1x was 2.5x
// too short on the slow runner and timed out events and gate at 5.2 min (godot #33) — after
// six earlier runs had been spent finding each ceiling one at a time.
//
// So `boot()` measures the ratio on every page and calls `setMeasuredClock()`, and the
// getters below compute their waits from that number at the moment a wait is created. A slow
// runner gets long waits automatically; a fast one is not slowed down. `preflight` still
// prints the measurement, so a mismatch is read from the log rather than inferred.

/** Fallback before anything is measured — the slowest ratio observed so far. */
export const CLOCK_FLOOR = 0.04

let measuredClock = CLOCK_FLOOR

/** Called from boot() with the ratio observed on the live page. */
export function setMeasuredClock(ratio) {
  if (Number.isFinite(ratio) && ratio > 0.005 && ratio < 2) measuredClock = ratio
}

export const measuredClockRate = () => measuredClock

/** Wall clock for `gameMs` of game time at the measured ratio, doubled for headroom. */
export const forGameMs = (gameMs, floorMs = 30_000) =>
  Math.max(floorMs, Math.round((gameMs / measuredClock) * 2))

export const BUDGET = {
  /** the page booting to `__neoReady`: startup, not game time, so not scaled by the clock */
  boot: 180_000,
  /** one movement leg: 8 m of walking is 1.8 s of game time; the floor covers a stall */
  get leg() { return forGameMs(8_000, 240_000) },
  /** a published field changing after an action — one or two frames */
  get field() { return forGameMs(400, 90_000) },
  /** the memory reveal: 8 lines x 2.8 s of game time */
  get memoryLines() { return forGameMs(8 * 2800, 480_000) },
  /** a test that plays the level end to end; the job's 90 min is the real ceiling */
  fullRun: 1_800_000,
}
