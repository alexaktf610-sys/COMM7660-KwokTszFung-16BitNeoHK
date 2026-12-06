import { test, expect } from '@playwright/test'
import { BUDGET, setMeasuredClock, wallFor } from './budget.js'

// Every wait in this file runs GAME time, not wall time.
//
// It used to be the other way round, and the file was a careful account of why: boot is 1.4 s
// here and 24 s on a runner (~17x), the game clock runs at 0.1-0.15x real time under software
// WebGL, the memory alone is 22.4 s of game time so it cost 150-220 s of wall clock there, and
// each wait was sized off a ratio measured at boot so the slow runner passed instead of
// failing. All of that still holds, and all of it is why the job cost 3,084 Actions minutes in
// thirteen days: a suite that waits for the slowest machine to simulate 35 s of game is
// exactly 25x more expensive on that machine, which is a bill, not a test.
//
// The build now carries `__neoAdvance(ms)` — the game's own `_tick_once()` run at a fixed
// 1/60 from the page (see main.gd). `waitGame` below steps that clock while it looks at the
// state, so a condition that used to cost a minute of runner time costs milliseconds. The
// wall-clock path is kept for builds without the hook (the Pages artifact the smoke job
// serves): `waitGame` falls back to `page.waitForFunction` with a `wallFor()` timeout.
export const SPAWN_Z = -5.0
export const WALL_Z = -14.0
export const RELIC_Z = -24.4
export const DOOR_Z = -33.0

export const state = (page) => page.evaluate(() => window.__neo)

/** Set by boot(): does this build carry the clock hook? null until a page has booted. */
let clockHook = null
export const hasClock = () => clockHook === true

/**
 * Run `gameMs` of game time now, instead of waiting for it to arrive.
 *
 * Up to 30 s per call (the build caps it); `waitGame` chunks anything longer.
 */
export async function advance(page, gameMs = BUDGET.advance) {
  await page.evaluate((ms) => window.__neoAdvance(ms), gameMs)
}

/**
 * Wait for a predicate on the published state, advancing the game clock while you wait.
 *
 * The loop runs *inside the page* — it is handed to `page.evaluate` as source, so a wait that
 * needs 200 steps of game time is one round trip rather than 200. That matters most on the
 * runner, where a round trip has been measured at 870 ms.
 *
 * The predicate must be self-contained: it is serialised, so it can only use `window.__neo`
 * and its single `arg` (numbers, strings, arrays — anything JSON carries). No module
 * constants, no closures over this file.
 */
export async function waitGame(page, predicate, arg = null, gameMs = BUDGET.leg, chunkMs = BUDGET.advance) {
  if (clockHook !== true) {
    // no hook: this build can only advance in real time. wallFor is sized for the slowest
    // ratio ever measured, so it is a backstop rather than a schedule.
    try {
      await page.waitForFunction(predicate, arg, { timeout: wallFor(gameMs) })
      return true
    } catch {
      return false
    }
  }
  const source = `(() => {
    if (typeof window.__neoAdvance !== 'function') return { hit: false, why: 'no clock hook' }
    const pred = (${predicate.toString()})
    const arg = ${JSON.stringify(arg === undefined ? null : arg)}
    const start = window.__neo ? window.__neo.t : 0
    const budget = ${Number(gameMs) / 1000}
    for (let i = 0; i < 20000; i++) {
      if (window.__neo && pred(arg)) return { hit: true, t: window.__neo.t }
      if (window.__neo && (window.__neo.t - start) >= budget) break
      window.__neoAdvance(${Number(chunkMs)})
    }
    return { hit: !!(window.__neo && pred(arg)), t: window.__neo ? window.__neo.t : 0 }
  })()`
  const r = await page.evaluate(source)
  return r.hit
}

/**
 * Hold keys for a span of GAME seconds.
 *
 * The survival rules are written in game time (1% of thirst is 60 s of it), so a test that
 * asserts them has to be able to spend game time without spending minutes of runner time.
 */
export async function holdGame(page, seconds) {
  if (clockHook !== true) {
    const t0 = (await state(page)).t
    await page.waitForFunction(([start, span]) => window.__neo.t - start >= span, [t0, seconds],
      { timeout: wallFor(seconds * 1000) })
    return
  }
  await advance(page, Math.round(seconds * 1000))
}

/** Let a just-queued action drain and publish — the build drains actions inside its tick. */
async function settle(page, gameMs = 70) {
  if (clockHook === true) await advance(page, gameMs)
  else await page.waitForTimeout(180)
}

/**
 * Hold the world still for the duration of `fn`.
 *
 * Advancing the clock on demand is only half of determinism: between two round trips the
 * engine keeps ticking on its own, so a walk that ends at a position arrives 0.3 s of game
 * time later than it measured. That is not a rounding error. With the old suite running
 * beside this one on the same machine, the player was pushed ~1.2 m past a build-enforced
 * stop; that put the capsule inside the door jamb, where 'w' plus 'a' wedges instead of
 * sliding, and the full-loop test then sat at z -32 for twelve seconds of game time holding
 * both keys — which reads exactly like a door that will not open.
 *
 * Counting (`+1`/`-1`) rather than a boolean: helpers call each other, and an inner release
 * would unfreeze the world while the outer walk is still going.
 */
export async function held(page, fn) {
  if (clockHook !== true) return fn()
  await page.evaluate(() => window.__neoHold(1))
  try {
    return await fn()
  } finally {
    await page.evaluate(() => window.__neoHold(-1))
  }
}

/**
 * Boot the build and wait for it to be *ready*, not merely to have published.
 *
 * Focus emulation is not optional. A backgrounded tab throttles Godot's loop to about
 * two physics ticks per ten seconds, so a test that skips this reads a frozen world
 * and concludes the build is broken.
 */
/**
 * Walk through the opening sequence: title menu, then the intro film, then the engine.
 *
 * The game does not exist until the film ends — that is what keeps the soundtrack off the
 * menu — so anything that waits on __neoReady has to get past this first. Dismissed the way
 * a player does (START, then SKIP), and skipped entirely when the build has no shell: an
 * older export, or the smoke job's artifact.
 */
export async function dismissIntro(page) {
  if (!(await page.evaluate(() => !!document.getElementById('neo-intro')))) return
  // The menu is its own document inside #neo-menu now, so PLAY is a click in that frame. The old
  // #neo-start button is still handled for older exports and for the smoke job's artifact.
  const play = page.frameLocator('#neo-menu').locator('[data-act="play"]')
  if (await page.evaluate(() => !!document.getElementById('neo-menu'))) {
    await play.click({ timeout: 20000 })
  } else {
    await page.click('#neo-start')
  }
  await page.waitForTimeout(400)
  if (await page.evaluate(() => !!document.getElementById('neo-skip'))) {
    await page.click('#neo-skip')
  }
}

export async function boot(page, label = 'T', extra = '') {
  const cdp = await page.context().newCDPSession(page)
  await cdp.send('Emulation.setFocusEmulationEnabled', { enabled: true })
  // pixel=0: the post-process filter halves the frame rate on the runner's software
  // renderer, which turns fixed waits into flaky timeouts. It is a look, not behaviour.
  // aa=0: 2x MSAA is on for players so thin ledges stop crawling; the suite asserts
  // published state, not pixels, and MSAA doubles shading cost on SwiftShader.
  // Relative, with no leading slash: a leading slash resolves from the server root and
  // discards any base path. That is invisible when the build sits at the root (the local
  // webServer, the CI artifact server) and a silent 404 when it does not — the published
  // build lives at /v1stats/, so the smoke job fetched /index.html and waited three minutes
  // for a page that had never loaded.
  // pace=3: the harness walks three times faster than a player. Not a gameplay change and not
  // a weakened assertion — every check is about where she ends up. Under software WebGL the
  // page renders at ~20 fps while physics advances 1/60 per frame, so she covers ~0.85 m per
  // second of wall clock; the 25 m route from the roof spawn to the bulkhead took longer than
  // any sane leg budget and three descent tests failed on a stair that was working.
  const paced = /pace=/.test(extra) ? extra : `${extra}&pace=3`
  // start=alley unless a test asks for somewhere else: the game itself now opens on the roof,
  // asleep, and the walking tests were written against the ground floor
  const placed = /start=/.test(paced) ? paced : `${paced}&start=alley`
  await page.goto(`index.html?p=${label}&pixel=0&aa=0&shadows=0${placed}`)
  // Three minutes, not one. A clean boot is 1.4 s here and ~30 s on the runner, but this
  // is a backstop, not an assertion: a Mac at load 10 took a boot past 60 s and three
  // boot tests failed on a build that was healthy. A timeout that fires on a busy machine
  // is a false negative, and false negatives cost more than slow ones.
  await dismissIntro(page)
  await waitForBoot(page)
  await page.waitForTimeout(250)

  // Does this build carry the clock hook? Everything below runs game time if it does. If it
  // does not — an older export, or the Pages artifact the smoke job serves — the helpers fall
  // back to wall-clock waits sized off the slowest runner ever measured.
  clockHook = await page.evaluate(() => typeof window.__neoAdvance === 'function')

  // Measure how fast this machine actually runs the game before sizing any wait from it.
  // The ratio has ranged 0.04x-0.29x across CI runners, so a constant cannot be right for
  // both; 1.5 s of wall clock is enough to read it to two places.
  const before = await page.evaluate(() => window.__neo.t)
  const w0 = Date.now()
  await page.waitForTimeout(1500)
  const after = await page.evaluate(() => window.__neo.t)
  setMeasuredClock((after - before) / ((Date.now() - w0) / 1000))

  return cdp
}

// 'hurt' is a test-only action: the rain needs half a minute of game time per percent,
// so a suite that reached zero health honestly would run for an hour.
const NAMED = new Set(['i', 'm', 'f', 'e', 'r', 'space', 'escape', 'esc', 'hurt'])

/**
 * A discrete action: `i`, `m`, `f`, `e`, `r`, `space`.
 *
 * Delivered through the build's `__neoAction` hook, which queues the name and runs the
 * same functions the keyboard runs, inside the physics frame. Two earlier versions went
 * through the input system and both were intermittently lost on the CI runner — a DOM
 * keydown (held keys fine, discrete keys not: I never opened the bag) and then
 * `Input.parse_input_event` (the vault failed six consecutive times while the same press
 * worked locally). The action hook is the same code path minus the two unreliable ones.
 */
export async function tap(page, key) {
  const name = key.toLowerCase()
  if (NAMED.has(name)) {
    await page.evaluate((n) => {
      if (typeof window.__neoAction !== 'function') {
        throw new Error('this build has no __neoAction hook — a discrete action cannot be delivered')
      }
      window.__neoAction(n)
    }, name === 'esc' ? 'escape' : name)
    // The action is drained inside the game's next tick, so spending 70 ms of game time is
    // what makes it observable. Waiting 180 ms of wall clock was the old way, and on a slow
    // runner that was three frames or none at all.
    await settle(page)
    return
  }
  await page.keyboard.press(key)
  await settle(page)
}

/**
 * Walk north until a predicate on the live state becomes true.
 *
 * Preferred over walking to a z: the end trigger sits at a fixed z, and a walk that
 * stops one frame short of it looks exactly like a broken ending.
 */
export async function walkUntil(page, predicate, limitMs = BUDGET.leg) {
  return held(page, async () => {
    await page.evaluate(() => window.__neoKeysSet('w'))
    let hit = false
    try {
      hit = await waitGame(page, predicate, null, limitMs)
    } finally {
      await page.evaluate(() => window.__neoKeysSet(''))
    }
    await settle(page, 60)
    return hit
  })
}

/**
 * Walk north until the player's z passes targetZ.
 *
 * The stop is the build's, not the harness's: `__neoStopAt` drops the key in the frame she
 * arrives, so there is no round trip to overshoot and nothing to detect as "stuck". The
 * loop this used to run — a wall-clock cap plus a no-movement-for-1.8-game-seconds detector
 * — existed because a wall-clock cap covers an unpredictable amount of ground: on a slow
 * runner thirty polls was shorter than one frame. Game time is now spent rather than waited
 * for, so the cap is exact and reaching it costs milliseconds.
 */
export async function walkTo(page, targetZ, limitMs = BUDGET.leg) {
  return held(page, async () => {
    await page.evaluate((z) => {
      if (typeof window.__neoStopAt !== 'function') throw new Error('this build has no __neoStopAt hook')
      window.__neoStopAt(z)
      window.__neoKeysSet('w')
    }, targetZ)
    try {
      await waitGame(page, (z) => window.__neo.z <= z, targetZ, limitMs)
    } finally {
      await page.evaluate(() => { window.__neoStopAt(null); window.__neoKeysSet('') })
    }
    await settle(page, 60)
    return state(page)
  })
}

/**
 * Hold keys *from the page* until the page sees a condition, then release.
 *
 * `window.__neoKeys = "wd"` is read by the build each physics tick, so the key comes up on
 * the next tick instead of whenever a CDP round trip finishes. That difference is the whole
 * difference between a harness that can steer and one that cannot: measured on this machine
 * under software WebGL, a real key release lands about 2.3 m late, which is most of a 2.6 m
 * doorway. Nothing here is a cheat — the game reads the same input vector it reads for a
 * keyboard, and the physical keys still work in parallel.
 */
export async function driveUntil(page, keys, fn, arg, timeout = BUDGET.leg) {
  const push = (k) => page.evaluate((v) => {
    if (typeof window.__neoKeysSet !== 'function') {
      throw new Error('this build has no __neoKeysSet hook — the keys cannot be driven from the page')
    }
    window.__neoKeysSet(v)
  }, k)
  return held(page, async () => {
    await push(keys)
    let hit = false
    try {
      // `timeout` is a budget of GAME time: the predicate is checked between steps of the
      // game's own clock, not between samples of a wall clock.
      hit = await waitGame(page, fn, arg, timeout)
    } finally {
      await push('')
    }
    await settle(page, 60)
    return hit
  })
}

/**
 * Cross the doorway and finish the run.
 *
 * The opening is 2.6 m and the capsule's radius is 0.44 m, so the corridor a straight walk
 * can use is about |x| < 0.85. Outside that, `w` presses her into the masonry beside the
 * door and she wedges instead of sliding — measured on this change: at x −0.96 holding `w`
 * and `a` she sat at z −32.0 for twelve seconds of game time, which reads as a door that
 * will not open. So: get on the centre line first, then walk straight through.
 *
 * The old version pushed laterally *while* walking, because a real-keyboard harness left her
 * metres off the line and a funnel along the end wall was the only way in. The stop hooks and
 * the held clock land her within half a metre, so the funnel now does the opposite of its job.
 *
 * The wait is on `ended`, not on a z: the ending fires at z −34.43 and freezes the player
 * there, so a wait for z −34.6 waits for something the game will never do.
 */
export async function passTheDoor(page, timeout = BUDGET.leg) {
  const s = await state(page)
  if (Math.abs(s.x) > 0.6) await strafeTo(page, 0)
  if (await driveUntil(page, 'w', () => window.__neo.ended === true, null, timeout)) return true

  // Second attempt only if the straight line was blocked: centre, then a funnel that pushes
  // east or west away from the near jamb rather than into it.
  const s2 = await state(page)
  if (s2.ended) return true
  await strafeTo(page, 0)
  return driveUntil(page, s2.x > 0 ? 'wa' : 'wd', () => window.__neo.ended === true, null, timeout)
}

export async function waitField(page, field, expected, timeout = BUDGET.field) {
  const hit = await waitGame(page, ([f, v]) => window.__neo && window.__neo[f] === v, [field, expected], timeout)
  if (!hit) {
    // Fail with the state, not with a bare timeout. A CI log that says only
    // "waitForFunction: Timeout 5000ms exceeded" cannot distinguish a game that never
    // received the input from one that received it and did not react — and both look
    // identical from outside (godot #25, #26).
    let dump = 'no state published'
    try {
      const s = await page.evaluate(() => window.__neo)
      if (s) {
        const keep = ['acts', 'bagOpen', 'bagSelected', 'memoryOpen', 'relicTaken', 'doorOpen', 'ended', 'x', 'z', 't', 'music']
        dump = JSON.stringify(Object.fromEntries(keep.filter((k) => k in s).map((k) => [k, s[k]])))
      }
    } catch {
      dump = 'the page did not answer'
    }
    throw new Error(`waitField: ${field} never became ${JSON.stringify(expected)} within ${timeout} ms of game time — ${dump}`)
  }
}

/**
 * Wait for line n of the memory.
 *
 * The reveal is driven by game time at 2.8 s a line. That was ninety seconds of wall clock
 * on a runner and is a fraction of a second now; the assertion is the same one — the line
 * arrived, not that the machine was fast.
 */
export async function waitLine(page, n, timeout = BUDGET.memoryLines) {
  // 250 ms steps: a line lands every 2.8 s of game time, so this cannot step past one.
  return waitGame(page, (n) => window.__neo && window.__neo.memoryLine >= n, n, timeout, 250)
}

export const logEvents = (page) =>
  page.evaluate(() => {
    try {
      return JSON.parse(localStorage.getItem('neo16.events') || '{"events":[]}').events
    } catch {
      return []
    }
  })

/** Strafe until the player is at x, mirroring walkTo. */
export async function strafeTo(page, x, timeout = BUDGET.leg) {
  // Stopped by the build, not by releasing the key.
  //
  // Releasing from the page is one round trip, which at 4.4 m/s is ~2 m of coast: asked for
  // the centre line and arriving at x -2.27, which is outside a 2.6 m doorway. The full-loop
  // test then pushed north into the masonry beside the opening for ten minutes and timed out
  // on `ended`, looking exactly like a broken ending.
  return held(page, async () => {
    const start = (await state(page)).x
    if (Math.abs(start - x) < 0.25) return true
    const key = start < x ? 'd' : 'a'
    await page.evaluate((t) => window.__neoStopXAt(t), x)
    try {
      return await driveUntil(
        page,
        key,
        ([t, k]) => (k === 'd' ? window.__neo.x >= t : window.__neo.x <= t),
        [x, key],
        timeout,
      )
    } finally {
      await page.evaluate(() => window.__neoStopXAt(null))
    }
  })
}

/**
 * Walk to a point, driving each axis from the page and waiting in-page.
 *
 * Two legs, in order, because a diagonal hold fights the colliders: the alley is a corridor
 * and a diagonal that clips a wall stops advancing one axis while the other still counts.
 * Every leg is a predicate on the bridge, so it is frame-rate independent.
 */
export async function walkToXZ(page, x, z, timeout = BUDGET.leg) {
  return held(page, async () => {
    const stopZ = (v) => page.evaluate((t) => window.__neoStopAt(t), v)
    const stopX = (v) => page.evaluate((t) => window.__neoStopXAt(t), v)

    // Each axis is stopped by the build, in the frame it reaches the target. Without that,
    // releasing the key is one round trip and she coasts ~2 m past — measured at 2.27 m on
    // z and 2.0 m on x, which put her outside a 2.2 m reach and made two rules untestable.
    const s0 = await state(page)
    if (Math.abs(s0.z - z) > 0.3) {
      await stopZ(z)
      await driveUntil(page, z < s0.z ? 'w' : 's',
        ([t, k]) => (k === 'w' ? window.__neo.z <= t : window.__neo.z >= t), [z, z < s0.z ? 'w' : 's'], timeout)
      await stopZ(null)
    }

    const s1 = await state(page)
    if (Math.abs(s1.x - x) > 0.3) {
      const k = x > s1.x ? 'd' : 'a'
      await stopX(x)
      await driveUntil(page, k,
        ([t, kk]) => (kk === 'd' ? window.__neo.x >= t : window.__neo.x <= t), [x, k], timeout)
      await stopX(null)
    }
    await settle(page, 60)
    return state(page)
  })
}

/**
 * Hold keys until the page itself sees a condition, then release.
 *
 * Superseded by `driveUntil`, which drives the build's own input vector. Kept because the
 * suite should be able to use a real keyboard too — but note that `crossWall` no longer
 * leans on physical keys: the vault is an event handler, and `tap` delivers it through the
 * build's action queue, which is the same code path without the input queue in between.
 */
export async function holdUntil(page, keys, fn, arg, timeout = BUDGET.leg) {
  return held(page, async () => {
    await page.evaluate((k) => window.__neoKeysSet([...k].join(',')), keys)
    let hit = false
    try {
      hit = await waitGame(page, fn, arg, timeout)
    } finally {
      await page.evaluate(() => window.__neoKeysSet(''))
    }
    await settle(page, 60)
    return hit
  })
}

/**
 * Get over the beam. Pressing SPACE is a jump unless the beam is actually in reach, and
 * a jump leaves the player on the same side — so the press has to be verified rather
 * than assumed, and retried after leaning into the wall.
 */
export async function crossWall(page) {
  return held(page, async () => {
    for (let attempt = 0; attempt < 6; attempt++) {
      if ((await state(page)).z < WALL_Z - 0.4) return
      await walkTo(page, WALL_Z + 0.9)

      // Hold forward until the game itself says the vault is available. Leaning in for a
      // fixed half second was a timing guess: on a slow runner the capsule had not crossed
      // into the band yet, Space was an ordinary jump, and the next wait timed out.
      await page.evaluate(() => window.__neoKeysSet('w'))
      let ready = false
      try {
        ready = await waitGame(
          page,
          // undefined means the build predates the field: press anyway rather than hang
          (w) => window.__neo && window.__neo.z > w && window.__neo.canVault !== false,
          WALL_Z - 0.2,
          BUDGET.field,
          50,
        )
      } finally {
        await page.evaluate(() => window.__neoKeysSet(''))
      }
      if (!ready) continue

      await settle(page, 60)
      await tap(page, 'space')
      // The arc is half a second of game time and the landing is what the next leg needs.
      if (await waitGame(page, (w) => window.__neo.z < w, WALL_Z - 0.4, BUDGET.field, 50)) return
    }
    throw new Error('could not vault the beam')
  })
}

/** Walk to the locket, take it, and dismiss the memory. The setup most tests need. */
export async function takeLocket(page) {
  await crossWall(page)

  // Ask the build where the locket is instead of knowing. It has moved twice — onto the
  // cabinet, and with the cabinet — and both times every test carrying the old coordinate
  // began failing in its setup, which reads as a slow suite rather than a wrong number.
  const relic = await page.evaluate(() => ({ x: window.__neo.relicX, z: window.__neo.relicZ }))

  // North to her row, then east until the game itself says the locket is in reach.
  //
  // The northward walk is *stopped by the build*, not by this harness: `__neoStopAt` tells
  // the game where to stop and it drops the key in the frame it arrives — which is what
  // `walkTo` now is, so this leg is delegated rather than repeated. Releasing from here
  // instead costs one CDP round trip, and on the runner that round trip was metres: three
  // tests in #27 ended pressed against the far wall at x 5.06, past a locket whose reach is
  // 2 m. The east leg needs no such care: it ends on a radius, and the cabinet stops her.
  await walkTo(page, relic.z + 0.6)

  await driveUntil(page, 'd', () => window.__neo.nearRelic === true, null, BUDGET.leg)

  // Walk back and try again rather than fail.
  //
  // The stop is handed to the build and should not be missed, but #30 caught it at
  // z −27.56 against a stop at −23.74: three metres past the row, against the far wall,
  // where a 2 m reach can never be satisfied. A harness that gives up there reports a game
  // fault that may not exist. Two seconds of walking back costs nothing and turns a false
  // negative into a pass — and if it still fails, the error names the position it reached.
  let s = await state(page)
  for (let attempt = 0; attempt < 2 && !s.nearRelic; attempt++) {
    if (s.z < relic.z - 1.0) {
      await driveUntil(page, 's', (z) => window.__neo.z >= z, relic.z - 0.4, BUDGET.leg)
    }
    await driveUntil(page, 'd', () => window.__neo.nearRelic === true, null, BUDGET.leg)
    s = await state(page)
  }

  if (!s.nearRelic) {
    throw new Error(`could not reach the locket: x ${s.x} z ${s.z}, relic ${relic.x}/${relic.z}`)
  }

  await tap(page, 'f')
  await waitField(page, 'relicTaken', true)
  await settle(page, 300)
}

export { test, expect }

/**
 * Wait for the build to signal `__neoReady`, reporting how far it got.
 *
 * The plain `waitForFunction` gave one line — "Timeout 180000ms exceeded" — which cannot tell
 * a hung boot from a slow one. This polls, prints the game clock and how many frames have been
 * drawn every ten seconds, logs the browser's console output on failure, and then throws the
 * same way so the test still fails.
 */
export async function waitForBoot(page) {
  const started = Date.now()
  let lastReport = 0
  const consoleLines = []
  const onConsole = (msg) => {
    const text = `${msg.type()}: ${msg.text()}`
    consoleLines.push(text)
    if (consoleLines.length > 40) consoleLines.shift()
  }
  page.on('console', onConsole)
  try {
    for (;;) {
      if (await page.evaluate(() => window.__neoReady === true).catch(() => false)) return
      const elapsed = Date.now() - started
      if (elapsed > BUDGET.boot) {
        const state = await page
          .evaluate(() => ({
            ready: window.__neoReady,
            hasNeo: typeof window.__neo === 'object' && window.__neo !== null,
            gameTime: window.__neo ? window.__neo.t : null,
            frames: window.__neo && window.__neo.frames ? window.__neo.frames : null,
          }))
          .catch((e) => ({ error: String(e) }))
        throw new Error(
          `boot did not reach __neoReady in ${Math.round(elapsed / 1000)}s\n` +
            `  last state: ${JSON.stringify(state)}\n` +
            `  console tail:\n    ${consoleLines.slice(-12).join('\n    ') || '(nothing logged)'}`,
        )
      }
      if (elapsed - lastReport >= 10_000) {
        lastReport = elapsed
        const state = await page
          .evaluate(() => ({
            t: window.__neo ? window.__neo.t : null,
            frames: window.__neo && window.__neo.frames ? window.__neo.frames : null,
          }))
          .catch(() => ({}))
        console.log(`  boot ${Math.round(elapsed / 1000)}s: ${JSON.stringify(state)}`)
      }
      await page.waitForTimeout(500)
    }
  } finally {
    page.off('console', onConsole)
  }
}

/**
 * Bring her to an x by pressing keys, with no hook involved.
 *
 * `strafeTo` leans on `window.__neoStopXAt`, and when that stops taking effect it returns
 * without complaint: the full-run test then pushed north at x -4.00, four metres outside a
 * 2.6 m doorway, for the whole leg budget and failed on "she should get through the doorway".
 * This measures and retries instead, so a broken hook cannot masquerade as a broken door.
 */
export async function center(page, target = 0, tol = 0.6, tries = 14) {
  for (let i = 0; i < tries; i++) {
    const s = await state(page)
    if (Math.abs(Number(s.x) - target) < tol) return true
    const key = Number(s.x) < target ? 'd' : 'a'
    await page.keyboard.down(key)
    await page.waitForTimeout(220)
    await page.keyboard.up(key)
  }
  return Math.abs(Number((await state(page)).x) - target) < tol
}
