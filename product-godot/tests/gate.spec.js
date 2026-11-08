import {
  test, expect, boot, state, tap, walkTo, waitField, takeLocket, logEvents,
  WALL_Z, RELIC_Z, SPAWN_Z,
} from './helpers.js'

test.describe('the gate', () => {
  test('without the locket the door stays shut, and the dead end is recorded', async ({ page }) => {
    await boot(page, 'G1')
    await walkTo(page, WALL_Z + 0.7)
    await tap(page, 'Space')
    await page.waitForTimeout(900)

    // walk straight past the relic without pressing F
    await walkTo(page, -30.8)
    await page.waitForTimeout(700)

    const s = await state(page)
    expect(s.doorOpen).toBe(false)
    expect(s.bag).toEqual([])

    const names = (await logEvents(page)).map((e) => e.name)
    expect(names).toContain('door_tried_shut')
  })

  test('with the locket the door opens', async ({ page }) => {
    await boot(page, 'G2')
    await takeLocket(page)
    await tap(page, 'e')
    await waitField(page, 'memoryOpen', false, 15_000)
    await walkTo(page, -30.8)
    await waitField(page, 'doorOpen', true, 10_000)
    expect((await state(page)).objective).toBe('leave')
  })

  test('restart keeps the locket and does not replay the memory', async ({ page }) => {
    await boot(page, 'G3')
    await takeLocket(page)
    await tap(page, 'e')
    await waitField(page, 'memoryOpen', false, 15_000)

    await tap(page, 'r')
    await page.waitForTimeout(600)

    const s = await state(page)
    expect(s.z).toBeCloseTo(SPAWN_Z, 0)
    expect(s.bag).toContain('locket')
    expect(s.relicTaken).toBe(true)
    expect(s.memoryOpen).toBe(false)
    expect(s.objective).toBe('leave')
  })

  test('restart before the locket leaves a clean run', async ({ page }) => {
    await boot(page, 'G4')
    await walkTo(page, -9.0)
    await tap(page, 'r')
    await page.waitForTimeout(600)

    const s = await state(page)
    expect(s.z).toBeCloseTo(SPAWN_Z, 0)
    expect(s.bag).toEqual([])
    expect(s.relicTaken).toBe(false)
    expect(s.objective).toBe('search')
  })
})
