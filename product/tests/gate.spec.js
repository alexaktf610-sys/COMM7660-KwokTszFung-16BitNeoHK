import { test, expect } from '@playwright/test'
import { boot, state, walkToTheLocket, takeTheLocket, finishMemory } from './helpers.js'

test.describe('no soft-lock', () => {
  test('the door is unreachable until the locket is taken', async ({ page }) => {
    await boot(page)

    const before = await page.evaluate(() => window.__neo.reachable())
    expect(before.reached, 'the far side must be sealed before the memory').toBe(false)
    expect(before.cells).toBeGreaterThan(500)
  })

  test('after the memory the far side is reachable', async ({ page }) => {
    await boot(page)
    await takeTheLocket(page)
    await finishMemory(page)

    const after = await page.evaluate(() => window.__neo.reachable())
    expect(after.reached).toBe(true)
  })

  test('walking past without pressing F leaves the door shut', async ({ page }) => {
    await boot(page)
    await walkToTheLocket(page)
    // F is required now, so the bag stays empty unless they interact
    const st = await state(page)
    expect(st.bag).toEqual([])
    expect(st.nearRelic).toBe(true)

    await page.evaluate(() => window.__neo.teleport(0, -31))
    const atDoor = await page.evaluate(() => {
      window.__neo.hold('KeyW', 1 / 60, 90)
      return window.__neo.state()
    })
    expect(atDoor.doorOpen).toBe(false)
    expect(atDoor.z).toBeGreaterThan(-33)
  })

  test('restart after the memory keeps the locket and skips the text', async ({ page }) => {
    await boot(page)
    await takeTheLocket(page)
    await finishMemory(page)

    const st = await page.evaluate(() => {
      window.__neo.restart()
      window.__neo.step(1 / 60, 30)
      return window.__neo.state()
    })
    expect(st.z).toBeCloseTo(-5, 1)     // back at the spawn
    expect(st.bag).toEqual(['locket']) // the bag survives
    expect(st.doorOpen).toBe(true)     // the door stays open
    expect(st.overlay.open).toBe(false) // and the memory does not replay
  })

  test('restart before the memory leaves a clean run', async ({ page }) => {
    await boot(page)

    const st = await page.evaluate(() => {
      window.__neo.restart()
      window.__neo.step(1 / 60, 10)
      return window.__neo.state()
    })
    expect(st.bag).toEqual([])
    expect(st.doorOpen).toBe(false)
    expect(st.ended).toBe(false)
    expect(st.relicTaken).toBe(false)
  })
})
