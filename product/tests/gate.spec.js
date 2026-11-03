import { test, expect } from '@playwright/test'
import { boot, state, walkToTheLocket, finishMemory } from './helpers.js'

test.describe('no soft-lock', () => {
  test('the door is unreachable until the locket is taken', async ({ page }) => {
    await boot(page)

    const before = await page.evaluate(() => window.__neo.reachable())
    expect(before.reached, 'the far side must be sealed before the memory').toBe(false)
    expect(before.cells).toBeGreaterThan(500)
  })

  test('after the memory the far side is reachable', async ({ page }) => {
    await boot(page)
    await walkToTheLocket(page)
    await finishMemory(page)

    const after = await page.evaluate(() => window.__neo.reachable())
    expect(after.reached).toBe(true)
  })

  test('the locket cannot be walked past', async ({ page }) => {
    await boot(page)
    await walkToTheLocket(page)
    // the whole point of the 4.5-unit radius: walking the centre line is enough
    expect((await state(page)).bag).toContain('locket')
  })

  test('restart after the memory keeps the locket and skips the text', async ({ page }) => {
    await boot(page)
    await walkToTheLocket(page)
    await finishMemory(page)

    const st = await page.evaluate(() => {
      window.__neo.restart()
      window.__neo.step(1 / 60, 30)
      return window.__neo.state()
    })
    expect(st.z).toBeCloseTo(2, 1)     // back at the spawn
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
