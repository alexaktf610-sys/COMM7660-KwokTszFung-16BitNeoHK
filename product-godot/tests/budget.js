// Budgets are GAME time now, not wall time, and they no longer depend on the machine.
//
// This file used to measure the runner's clock ratio at boot (0.29x on one runner, 0.04x on
// the next — a 7x spread on the same image) and size every wait from it. That was the right
// call while a rendered frame was the only thing moving the game clock: it turned a false
// failure into a slow pass. It was also the whole bill. A wait sized for a 0.04x runner takes
// 25x longer there by construction, so the runner being slow made the suite 25x more
// expensive instead of 25x less useful — 3,084 Actions minutes in thirteen days, ~95% of it
// the single `npx playwright test` step.
//
// The build now exposes `__neoAdvance(ms)` (main.gd, `_install_clock_bridge`), so the harness
// runs game time instead of waiting for it. A full loop is ~35 s of game time: ~0.3 s of wall
// clock here, a couple of seconds on the runner, same assertions. Every budget below is
// milliseconds of *game time* except `boot` and `fullRun`, which are wall-clock facts about
// process start and about how long a browser is allowed to live.

/** Fallback before anything is measured — the slowest ratio observed so far. */
export const CLOCK_FLOOR = 0.04

let measuredClock = CLOCK_FLOOR

/**
 * Called from boot() with the ratio observed on the live page.
 *
 * Nothing sizes a wait from this any more. It is still measured and printed because a runner
 * that has dropped to 0.04x is worth seeing in the log next to a pass — it explains a slow
 * suite without anyone having to infer it from a timeout two hours later.
 */
export function setMeasuredClock(ratio) {
  if (Number.isFinite(ratio) && ratio > 0.005 && ratio < 2) measuredClock = ratio
}

export const measuredClockRate = () => measuredClock

/**
 * Wall-clock timeout for a build with no clock hook — the Pages artifact the smoke job
 * serves, or any export older than the hook. Sized off the slowest ratio ever measured, so
 * it is deliberately absurd: a backstop, not a schedule.
 */
export const wallFor = (gameMs) => Math.round(gameMs / CLOCK_FLOOR)

export const BUDGET = {
  /**
   * The page booting to `__neoReady`: startup, not game time — wall clock, unscaled.
   *
   * Seven minutes, not three. The same commit `35a3119d` failed run #46 and passed run #74,
   * with all three shards dying on this one timeout at 180 s; a budget that the identical
   * build can miss is measuring the runner's load, not the build. `waitForBoot` also logs
   * how far the boot got, so a real hang still reports where it stopped instead of only
   * saying "timeout".
   */
  boot: 420_000,
  /**
   * One movement leg. The route from the roof spawn to the bulkhead is 25 m, and on this Mac
   * the page now renders at about 0.56x real time — enough that a 12 s leg stopped dead 14 m
   * in and three descent tests failed on a stair that was working. 30 s covers the longest
   * single leg with the whole stall margin still on top.
   */
  leg: 30_000,
  /** a published field changing after an action — one or two frames */
  field: 3_000,
  /** the memory reveal: 8 lines x 2.8 s of game time */
  memoryLines: 28_000,
  /** how much game time one step of an advance-wait buys */
  advance: 100,
  /**
   * A test that plays the level end to end. Wall clock, not game time: the route is driven by
   * `__neoAdvance`, but the browser still has to boot and render its way through it.
   *
   * Thirty minutes. The runner plays this at about 0.04x real time, so the ~35 s of game time
   * the route uses costs 15-25 minutes there; 1200 s was still on the wrong side of that (run #67
   * killed it at 20.2 minutes, twice). loop.spec.js also sets retries: 0, because a retry doubles
   * the cost of the slowest test in the suite and only the 90-minute job cap was catching it. Run #63 killed the
   * full run at 5.2 minutes with "Test timeout of 300000ms exceeded" — the five minutes it had
   * here — while the same test passes locally in 4.6 minutes. No headroom at all on the runner,
   * so the number was timing the machine. Fifteen keeps every assertion and leaves the 90-minute
   * job cap to catch a genuine hang.
   */
  fullRun: 1_800_000,
}
