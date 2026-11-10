import { test, expect } from '@playwright/test'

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
  await page.goto(`/index.html?p=${label}&pixel=0`)
  await page.waitForFunction(() => window.__neoReady === true, null, { timeout: 60_000 })
  await page.waitForTimeout(250)
  return cdp
}

export async function tap(page, key, hold = 90) {
  await page.keyboard.down(key)
  await page.waitForTimeout(hold)
  await page.keyboard.up(key)
  await page.waitForTimeout(140)
}

/**
 * Walk north until a predicate on the live state becomes true.
 *
 * Preferred over walking to a z: the end trigger sits at a fixed z, and a walk that
 * stops one frame short of it looks exactly like a broken ending.
 */
export async function walkUntil(page, predicate, limitMs = 25_000) {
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
export async function walkTo(page, targetZ, limitMs = 90_000) {
  await page.keyboard.down('w')
  const t0 = Date.now()
  let s = await state(page)
  let last = s.z
  let still = 0
  while (Date.now() - t0 < limitMs) {
    s = await state(page)
    if (s.z <= targetZ) break
    if (Math.abs(s.z - last) < 0.02) still++
    else { still = 0; last = s.z }
    if (still > 30) break
    await page.waitForTimeout(70)
  }
  await page.keyboard.up('w')
  await page.waitForTimeout(180)
  return s
}

export async function waitField(page, field, expected, timeout = 20_000) {
  await page.waitForFunction(
    ([f, v]) => window.__neo && window.__neo[f] === v,
    [field, expected],
    { timeout },
  )
}

/**
 * Wait for line n of the memory.
 *
 * Generous on purpose: the reveal is driven by game time at 2.8 s a line, and on a CI
 * runner the game advances at roughly a third of real time under software WebGL, so the
 * full eight lines can take ninety seconds of wall clock. The assertion is about the
 * content, not the throughput.
 */
export async function waitLine(page, n, timeout = 150_000) {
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
export async function strafeTo(page, x) {
  const start = (await state(page)).x
  const key = start < x ? 'd' : 'a'
  await page.keyboard.down(key)
  for (let i = 0; i < 300; i++) {
    const cur = (await state(page)).x
    if (key === 'd' ? cur >= x : cur <= x) break
    await page.waitForTimeout(60)
  }
  await page.keyboard.up(key)
  await page.waitForTimeout(250)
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
        { timeout: 6000 },
      )
      ready = true
    } catch {
      // never got into the band: release and step back for another attempt
    }
    await page.keyboard.up('w')
    if (!ready) continue

    await page.waitForTimeout(60)
    await tap(page, 'Space')
    try {
      await page.waitForFunction((w) => window.__neo.z < w, WALL_Z - 0.4, { timeout: 5000 })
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

  await walkTo(page, RELIC_Z)

  // Then slide east until the *game* says the locket is in reach, rather than for a
  // fixed number of metres. At software-renderer frame rates the capsule overshoots by
  // a different amount every run, so a scripted path is a coin toss; the distance here
  // is the same one the pickup uses.
  await page.keyboard.down('d')
  try {
    await page.waitForFunction((t) => {
      const s = window.__neo
      return Math.hypot(s.x - 3.9, s.z - t) < 1.7
    }, RELIC_Z, { timeout: 20_000 })
  } finally {
    await page.keyboard.up('d')
  }
  await page.waitForTimeout(200)

  await tap(page, 'f')
  await waitField(page, 'relicTaken', true)
  await page.waitForTimeout(300)
}

export { test, expect }
