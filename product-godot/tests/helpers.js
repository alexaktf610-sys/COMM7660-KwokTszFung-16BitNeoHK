import { test, expect } from '@playwright/test'
import { BUDGET, setMeasuredClock } from './budget.js'

// Every wait in this file is sized for the CI runner, not for a laptop.
//
// Measured: boot is 1.4 s here and 24 s there (~17x), and the game clock runs at 0.1-0.15x
// real time under software WebGL. The memory alone is 22.4 s of game time, which is 150-220 s
// of wall clock there. Waits that were fine locally fired on a healthy build, one per run,
// and each one looked like a product bug until the boot ratio was measured (#27-#31).
export const SPAWN_Z = -5.0
export const WALL_Z = -14.0
export const RELIC_Z = -24.4
export const DOOR_Z = -33.0

export const state = (page) => page.evaluate(() => window.__neo)

/**
 * Boot the build and wait for it to be *ready*, not merely to have published.
 *
 * Focus emulation is not optional. A backgrounded tab throttles Godot's loop to about
 * two physics ticks per ten seconds, so a test that skips this reads a frozen world
 * and concludes the build is broken.
 */
export async function boot(page, label = 'T') {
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
  await page.goto(`index.html?p=${label}&pixel=0&aa=0`)
  // Three minutes, not one. A clean boot is 1.4 s here and ~30 s on the runner, but this
  // is a backstop, not an assertion: a Mac at load 10 took a boot past 60 s and three
  // boot tests failed on a build that was healthy. A timeout that fires on a busy machine
  // is a false negative, and false negatives cost more than slow ones.
  await page.waitForFunction(() => window.__neoReady === true, null, { timeout: BUDGET.boot })
  await page.waitForTimeout(250)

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
    await page.waitForTimeout(180)
    return
  }
  await page.keyboard.press(key)
  await page.waitForTimeout(180)
}

/**
 * Walk north until a predicate on the live state becomes true.
 *
 * Preferred over walking to a z: the end trigger sits at a fixed z, and a walk that
 * stops one frame short of it looks exactly like a broken ending.
 */
export async function walkUntil(page, predicate, limitMs = BUDGET.leg) {
  await page.keyboard.down('w')
  const t0 = Date.now()
  let hit = false
  while (Date.now() - t0 < limitMs) {
    hit = await page.evaluate(predicate)
    if (hit) break
    await page.waitForTimeout(70)
  }
  await page.keyboard.up('w')
  await page.waitForTimeout(200)
  return hit
}

/**
 * Walk north until the player's z passes targetZ.
 *
 * The cap is generous and there is a stuck detector, because a wall-clock cap alone is
 * wrong here: the game runs on fixed physics ticks, so on a slow runner it advances
 * slower than real time and a sane-looking 25 s covers far less ground than it does on
 * a laptop. The stuck detector stops a walk that has hit a wall from burning the cap.
 */
export async function walkTo(page, targetZ, limitMs = BUDGET.leg) {
  await page.keyboard.down('w')
  const t0 = Date.now()
  let s = await state(page)
  let last = s.z
  let lastMoveT = s.t
  while (Date.now() - t0 < limitMs) {
    s = await state(page)
    if (s.z <= targetZ) break
    if (Math.abs(s.z - last) >= 0.02) { last = s.z; lastMoveT = s.t }
    // Stuck means "no movement for 1.8 SECONDS OF GAME TIME", not "thirty polls".
    // Thirty polls is 2.1 s of wall clock — shorter than one frame on the runner, where
    // the state legitimately does not change while she is mid-stride. That made this
    // detector fire on a healthy walk, return early, and turn `crossWall` into six failed
    // vault attempts (godot #28: "could not vault the beam", intermittently).
    else if (s.t - lastMoveT > 1.8) break
    await page.waitForTimeout(70)
  }
  await page.keyboard.up('w')
  await page.waitForTimeout(180)
  return s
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
  await push(keys)
  let hit = false
  try {
    await page.waitForFunction(fn, arg, { timeout })
    hit = true
  } catch {
    hit = false
  } finally {
    await push('')
  }
  await page.waitForTimeout(150)
  return hit
}

/**
 * Cross the doorway and finish the run.
 *
 * The opening is 2.6 m wide. Drive north, and push laterally toward the centre line so
 * axis-separated collision slides her along the end wall into the gap if she is off it.
 * The wait is on `ended`, not on a z: the ending fires at z −34.43 and *freezes* the
 * player there, so a wait for z −34.6 waits for something the game will never do.
 */
export async function passTheDoor(page, timeout = BUDGET.leg) {
  const s = await state(page)
  const keys = s.x > 0.4 ? 'wa' : s.x < -0.4 ? 'wd' : 'w'
  return driveUntil(page, keys, () => window.__neo.ended === true, null, timeout)
}

export async function waitField(page, field, expected, timeout = BUDGET.field) {
  try {
    await page.waitForFunction(
      ([f, v]) => window.__neo && window.__neo[f] === v,
      [field, expected],
      { timeout },
    )
  } catch {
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
    throw new Error(`waitField: ${field} never became ${JSON.stringify(expected)} within ${timeout} ms — ${dump}`)
  }
}

/**
 * Wait for line n of the memory.
 *
 * Generous on purpose: the reveal is driven by game time at 2.8 s a line, and on a CI
 * runner the game advances at roughly a third of real time under software WebGL, so the
 * full eight lines can take ninety seconds of wall clock. The assertion is about the
 * content, not the throughput.
 */
export async function waitLine(page, n, timeout = BUDGET.memoryLines) {
  await page.waitForFunction((n) => window.__neo && window.__neo.memoryLine >= n, n, { timeout })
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
}

/**
 * Walk to a point, driving each axis from the page and waiting in-page.
 *
 * Two legs, in order, because a diagonal hold fights the colliders: the alley is a corridor
 * and a diagonal that clips a wall stops advancing one axis while the other still counts.
 * Every leg is a predicate on the bridge, so it is frame-rate independent.
 */
export async function walkToXZ(page, x, z, timeout = BUDGET.leg) {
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
  await page.waitForTimeout(200)
  return state(page)
}

/**
 * Hold keys until the page itself sees a condition, then release.
 *
 * Superseded by `driveUntil`, which drives the build's own input vector. Kept because a
 * real keyboard is still a thing the suite should be able to use — crossWall leans on
 * physical keys, and that is deliberate: the vault is an event handler reading `keydown`,
 * not a movement axis.
 */
export async function holdUntil(page, keys, fn, arg, timeout = BUDGET.leg) {
  for (const k of keys) await page.keyboard.down(k)
  let hit = false
  try {
    await page.waitForFunction(fn, arg, { timeout })
    hit = true
  } catch {
    hit = false
  } finally {
    for (const k of keys) await page.keyboard.up(k)
  }
  await page.waitForTimeout(200)
  return hit
}

/**
 * Get over the beam. Pressing SPACE is a jump unless the beam is actually in reach, and
 * a jump leaves the player on the same side — so the press has to be verified rather
 * than assumed, and retried after leaning into the wall.
 */
export async function crossWall(page) {
  for (let attempt = 0; attempt < 6; attempt++) {
    if ((await state(page)).z < WALL_Z - 0.4) return
    await walkTo(page, WALL_Z + 0.9)

    // Hold forward until the game itself says the vault is available. Leaning in for a
    // fixed half second was a timing guess: on a slow runner the capsule had not crossed
    // into the band yet, Space was an ordinary jump, and the next wait timed out.
    await page.keyboard.down('w')
    let ready = false
    try {
      await page.waitForFunction(
        // undefined means the build predates the field: press anyway rather than hang
        (w) => window.__neo && window.__neo.z > w && window.__neo.canVault !== false,
        WALL_Z - 0.2,
        { timeout: BUDGET.field },
      )
      ready = true
    } catch {
      // never got into the band: release and step back for another attempt
    }
    await page.keyboard.up('w')
    if (!ready) continue

    await page.waitForTimeout(60)
    await tap(page, 'space')
    try {
      await page.waitForFunction((w) => window.__neo.z < w, WALL_Z - 0.4, { timeout: BUDGET.field })
      return
    } catch {
      // the vault started but has not landed: give it one more press before retrying
    }
  }
  throw new Error('could not vault the beam')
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
  // the game where to stop and it drops the key in the frame it arrives. Releasing from
  // here instead costs one CDP round trip, and on the runner that round trip was metres —
  // three tests in #27 ended pressed against the far wall at x 5.06, past a locket whose
  // reach is 2 m. The east leg needs no such care: it ends on a radius, and the cabinet
  // stops her anyway.
  await page.evaluate((z) => {
    if (typeof window.__neoStopAt !== 'function') throw new Error('this build has no __neoStopAt hook')
    window.__neoStopAt(z)
    window.__neoKeysSet('w')
  }, relic.z + 0.6)
  try {
    await page.waitForFunction((z) => window.__neo.z <= z, relic.z + 0.6, { timeout: BUDGET.leg })
  } finally {
    await page.evaluate(() => { window.__neoKeysSet(''); window.__neoStopAt(null) })
  }
  await page.waitForTimeout(150)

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
  await page.waitForTimeout(300)
}

export { test, expect }
