// One place for how slow the CI runner is, and every wait derived from it.
//
// The measurements, taken from the boot tests and the suite's own timings:
//
//   boot            1.4 s here, ~24 s on the runner        (~17x)
//   game clock      0.10-0.15 game seconds per wall second (~7-10x)
//   full suite      8.9 min here, 47.1 min there           (~5x)
//
// These cost six runs to learn (#27-#32) because each wait was sized on a laptop and each
// one failed in turn, looking like a product bug every time: the vault window, the pickup
// reach, the memory reveal. Nothing was wrong with the game in any of those runs.
//
// So: waits are named budgets here, not numbers scattered across the helpers, and if a
// runner changes speed this file is the only edit. `preflight` prints the measured values
// at the start of every run, so a mismatch is read rather than inferred from timeouts.

/** Wall clock per game second, worst case. Used to convert a game-time budget to a wait. */
export const CLOCK_SLOWDOWN = 0.10

/** A wait for `gameMs` of game time, doubled for headroom, never below `floorMs`. */
export const forGameMs = (gameMs, floorMs = 30_000) =>
  Math.max(floorMs, Math.round((gameMs / CLOCK_SLOWDOWN) * 2))

export const BUDGET = {
  /** the page booting to `__neoReady` — measured 24 s there */
  boot: 180_000,
  /** one movement leg: a few metres, and a stop the build enforces itself */
  leg: 240_000,
  /** a published field changing after an action — one or two frames */
  field: 90_000,
  /** a whole memory reveal: 8 lines x 2.8 s of game time (22.4 s), which is 448 s at 0.1x */
  memoryLines: forGameMs(8 * 2800, 480_000),
  /** one test that plays the level end to end, boot included */
  fullRun: 900_000,
}
