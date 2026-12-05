import { test, expect, boot, state, tap, walkTo, crossWall, WALL_Z } from './helpers.js'

test.describe('the vault', () => {
  test('arcs over the wall rather than cutting across it', async ({ page }) => {
    await boot(page, 'V1')
    await walkTo(page, WALL_Z + 0.7)
    // lean into the beam: SPACE is a jump unless the beam is really in reach
    await page.keyboard.down('w')
    await page.waitForTimeout(500)
    await page.keyboard.up('w')
    await page.waitForTimeout(120)

    const before = await state(page)

    // The apex is measured by the game, not from here: `window.__neo` is a published snapshot,
    // so a 10 ms sampler still reads flat when the whole arc falls between two publishes on a
    // slow runner. main.gd tracks the peak of each vault and publishes it as `vaultPeak`.
    await page.keyboard.down('Space')
    await page.waitForFunction((w) => window.__neo.z < w, WALL_Z - 0.5, { timeout: 30_000 })
    await page.keyboard.up('Space')
    await page.waitForTimeout(300)

    const after = await state(page)
    expect(after.vaultPeak).toBeGreaterThan(before.y + 0.3)
    expect(after.z).toBeLessThan(WALL_Z)
    expect(after.y).toBeCloseTo(before.y, 1)
    expect(after.vaulting).toBe(false)
  })

  test('SPACE on the far side vaults back over the beam', async ({ page }) => {
    await boot(page, 'V2')
    await crossWall(page)
    await page.waitForFunction((w) => window.__neo.z < w, WALL_Z - 0.5, { timeout: 30_000 })
    await page.waitForTimeout(400)

    const landed = await state(page)
    expect(landed.z).toBeLessThan(WALL_Z)

    // Walk back at the beam until the game itself says it is takeable from this side —
    // the reach used to be south-only, so this is the assertion that it is not any more.
    await page.keyboard.down('s')
    await page.waitForFunction(() => window.__neo.canVault === true, null, { timeout: 60_000 })
    await page.keyboard.up('s')
    await page.waitForTimeout(150)

    await tap(page, 'Space')
    await page.waitForFunction(() => window.__neo.vaulting === false, null, { timeout: 60_000 })

    const back = await state(page)
    expect(back.z).toBeGreaterThan(WALL_Z)          // back on the near side
    expect(back.z).toBeCloseTo(WALL_Z + 1.9, 0)     // at the landing, not merely past the beam
  })
})
