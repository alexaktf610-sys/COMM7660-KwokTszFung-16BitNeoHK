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

/** Walk to the locket, take it, and dismiss the memory. The setup most tests need. */
export async function takeLocket(page) {
  await walkTo(page, WALL_Z + 0.7)
  await tap(page, 'Space')
  await page.waitForTimeout(900)
  await walkTo(page, RELIC_Z + 0.6)
  await tap(page, 'f')
  await waitField(page, 'relicTaken', true)
  await page.waitForTimeout(300)
}

export { test, expect }
