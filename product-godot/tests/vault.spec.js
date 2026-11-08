import { test, expect, boot, state, tap, walkTo, WALL_Z } from './helpers.js'

test.describe('the vault', () => {
  test('arcs over the wall rather than cutting across it', async ({ page }) => {
    await boot(page, 'V1')
    await walkTo(page, WALL_Z + 0.7)

    const before = await state(page)

    // Sample the flight in the page, not over CDP. The arc lasts half a second, and a
    // round trip per sample is slow enough under a software renderer to miss the apex
    // entirely — which reads as "the vault does not rise" when it rose fine.
    await page.evaluate(() => {
      window.__peak = 0
      window.__sampler = setInterval(() => {
        if (window.__neo && window.__neo.y > window.__peak) window.__peak = window.__neo.y
      }, 10)
    })

    await page.keyboard.down('Space')
    await page.waitForFunction(() => window.__neo.vaulting === true, null, { timeout: 5_000 })
    await page.waitForFunction(() => window.__neo.vaulting === false, null, { timeout: 10_000 })
    await page.keyboard.up('Space')

    const peak = await page.evaluate(() => {
      clearInterval(window.__sampler)
      return window.__peak
    })
    await page.waitForTimeout(300)

    const after = await state(page)
    expect(peak).toBeGreaterThan(before.y + 0.3)
    expect(after.z).toBeLessThan(WALL_Z)
    expect(after.y).toBeCloseTo(before.y, 1)
    expect(after.vaulting).toBe(false)
  })

  test('pressing SPACE on the far side does nothing', async ({ page }) => {
    await boot(page, 'V2')
    await walkTo(page, WALL_Z + 0.7)
    await tap(page, 'Space')
    // wait for the arc to finish, not for a second of wall clock: on a slow runner the
    // body was still in the air when this used to read "landed"
    await page.waitForFunction(() => window.__neo.vaulting === false, null, { timeout: 30_000 })
    await page.waitForTimeout(200)

    const landed = await state(page)
    expect(landed.z).toBeLessThan(WALL_Z)

    await tap(page, 'Space')
    await page.waitForTimeout(700)

    const s = await state(page)
    expect(s.vaulting).toBe(false)
    expect(s.z).toBeCloseTo(landed.z, 1)
  })
})
