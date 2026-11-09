import {
  test, expect, boot, state, tap, walkTo, waitField, waitLine, logEvents,
  WALL_Z, RELIC_Z, walkUntil,
} from './helpers.js'

test.describe('the core loop', () => {
  test('runs from spawn to the far side', async ({ page }) => {
    await boot(page, 'L1')

    // the wall stops her, the vault carries her over
    await walkTo(page, WALL_Z + 0.7)
    const atWall = await state(page)
    expect(atWall.z).toBeGreaterThan(WALL_Z)

    await tap(page, 'Space')
    // Wait for the outcome, not for `vaulting` to be observed true. The arc lasts half a
    // second and a page rendering at 2 fps evaluates a waitForFunction once per frame,
    // so the flag can rise and fall between two polls — the vault happens, the test
    // never sees it, and the failure reads as "the vault did not fire".
    await page.waitForFunction((w) => window.__neo.z < w, WALL_Z - 0.5, { timeout: 30_000 })
    expect((await state(page)).vaulting).toBe(false)

    // the locket
    await walkTo(page, RELIC_Z + 0.6)
    await tap(page, 'f')
    await waitField(page, 'relicTaken', true)
    expect((await state(page)).bag).toContain('locket')

    // the memory, all eight lines
    await waitField(page, 'memoryOpen', true, 15_000)
    await waitLine(page, 7)   // the default, sized for a slow runner
    await tap(page, 'e')
    await waitField(page, 'memoryOpen', false, 15_000)

    // the gate, and the far side
    await walkTo(page, -30.8)
    await waitField(page, 'doorOpen', true, 10_000)
    await walkTo(page, -34.8)
    await waitField(page, 'ended', true, 10_000)

    const end = await state(page)
    expect(end.bag).toContain('locket')
    expect(end.objective).toBe('leave')

    // and it keeps publishing after the ending: a frozen snapshot is indistinguishable
    // from a run that never finished
    await page.waitForTimeout(700)
    expect((await state(page)).t).toBeGreaterThan(end.t)
  })

  test('the memory can be dismissed at the first line', async ({ page }) => {
    await boot(page, 'L2')
    await walkTo(page, WALL_Z + 0.7)
    await tap(page, 'Space')
    await page.waitForTimeout(900)
    await walkTo(page, RELIC_Z + 0.6)
    await tap(page, 'f')
    await waitField(page, 'memoryOpen', true, 15_000)

    // a second and a half in: one line at most
    await page.waitForTimeout(300)
    await tap(page, 'e')
    await waitField(page, 'memoryOpen', false, 15_000)

    const s = await state(page)
    expect(s.bag).toContain('locket')

    // and the gate still opens, because the bag is the authority
    await walkTo(page, -30.8)
    await waitField(page, 'doorOpen', true, 10_000)
  })

})
