import { test, expect } from '@playwright/test'
import { boot, state, walkToTheLocket, finishMemory, approachDoor } from './helpers.js'

test.describe('the core loop', () => {
  test('walking the alley takes the locket without a keypress', async ({ page }) => {
    await boot(page)
    expect((await state(page)).bag).toEqual([])

    await walkToTheLocket(page)

    const st = await state(page)
    expect(st.bag, 'the locket should be picked up automatically').toEqual(['locket'])
    expect(st.relicTaken).toBe(true)
  })

  test('taking the locket opens the memory and reveals every line', async ({ page }) => {
    await boot(page)
    await walkToTheLocket(page)

    expect((await state(page)).overlay.open).toBe(true)
    expect((await state(page)).overlay.revealed).toBe(0)

    // the reveal is on the simulation clock, so this is instant
    const after = await page.evaluate(() => {
      window.__neo.step(0.1, 250)
      return window.__neo.state().overlay
    })
    expect(after.revealed).toBe(8)
    expect(after.closing).toBe(true)
  })

  test('closing the memory opens the door', async ({ page }) => {
    await boot(page)
    await walkToTheLocket(page)
    await finishMemory(page)

    const st = await state(page)
    expect(st.doorOpen).toBe(true)
    expect(st.doorAngle).toBeLessThan(-1)
  })

  test('walking through the open door ends the prototype', async ({ page }) => {
    await boot(page)
    await walkToTheLocket(page)
    await finishMemory(page)
    await approachDoor(page)

    const st = await page.evaluate(() => {
      window.__neo.hold('KeyW', 1 / 60, 120)
      return window.__neo.state()
    })
    expect(st.ended).toBe(true)
    expect(st.z).toBeLessThan(-34)
    expect(st.bag).toEqual(['locket'])
  })

  test('the door will not open without the locket', async ({ page }) => {
    await boot(page)
    await approachDoor(page)

    const st = await page.evaluate(() => {
      window.__neo.hold('KeyW', 1 / 60, 120)
      return window.__neo.state()
    })
    expect(st.doorOpen).toBe(false)
    expect(st.ended).toBe(false)
    // stopped short of the threshold
    expect(st.z).toBeGreaterThan(-33)
  })
})
