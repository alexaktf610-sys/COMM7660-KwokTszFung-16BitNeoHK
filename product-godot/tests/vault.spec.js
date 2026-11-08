import { test, expect, boot, state, tap, walkTo, WALL_Z } from './helpers.js'

test.describe('the vault', () => {
  test('arcs over the wall rather than cutting across it', async ({ page }) => {
    await boot(page, 'V1')
    await walkTo(page, WALL_Z + 0.7)

    const before = await state(page)
    await page.keyboard.down('Space')

    // sample the flight: the body has to rise, not teleport
    const ys = []
    for (let i = 0; i < 12; i++) {
      const s = await state(page)
      ys.push(s.y)
      await page.waitForTimeout(45)
    }
    await page.keyboard.up('Space')
    await page.waitForTimeout(400)

    const after = await state(page)
    expect(Math.max(...ys)).toBeGreaterThan(before.y + 0.3)
    expect(after.z).toBeLessThan(WALL_Z)
    expect(after.y).toBeCloseTo(before.y, 1)
    expect(after.vaulting).toBe(false)
  })

  test('pressing SPACE on the far side does nothing', async ({ page }) => {
    await boot(page, 'V2')
    await walkTo(page, WALL_Z + 0.7)
    await tap(page, 'Space')
    await page.waitForTimeout(1_000)

    const landed = await state(page)
    expect(landed.z).toBeLessThan(WALL_Z)

    await tap(page, 'Space')
    await page.waitForTimeout(700)

    const s = await state(page)
    expect(s.vaulting).toBe(false)
    expect(s.z).toBeCloseTo(landed.z, 1)
  })
})
