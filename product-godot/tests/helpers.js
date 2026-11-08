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
  await page.goto(`/index.html?p=${label}`)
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

/** Walk north until the player's z passes targetZ, or give up. */
export async function walkTo(page, targetZ, limitMs = 25_000) {
  await page.keyboard.down('w')
  const t0 = Date.now()
  let s = await state(page)
  while (Date.now() - t0 < limitMs) {
    s = await state(page)
    if (s.z <= targetZ) break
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

export async function waitLine(page, n, timeout = 35_000) {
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
