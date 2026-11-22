import { test, expect, boot, state, SPAWN_Z, dismissIntro } from './helpers.js'
import { BUDGET, measuredClockRate } from './budget.js'

const REQUIRED = [
  'v', 'build',
  'x', 'y', 'z', 'heading', 'vaulting', 'canVault',
  'nearRelic', 'relicX', 'relicZ',
  'relicTaken', 'loot', 'doorOpen', 'ended', 't',
  'bag', 'bagOpen', 'bagSelected',
  'memoryOpen', 'memoryLine',
  'objective', 'controls',
  'music', 'musicPos', 'musicVol',
  'events', 'session',
]

test.describe('the Godot build boots', () => {
  test('publishes a ready scene at the spawn point', async ({ page }) => {
    await boot(page, 'B1')
    const s = await state(page)
    expect(s.build).toBe('godot')
    expect(s.v).toBe(1)
    expect(s.session).toBe('B1')
    expect(s.z).toBeCloseTo(SPAWN_Z, 1)
    expect(s.ended).toBe(false)
  })

  test('publishes every field the suite relies on', async ({ page }) => {
    await boot(page, 'B2')
    const s = await state(page)
    for (const field of REQUIRED) {
      expect(Object.prototype.hasOwnProperty.call(s, field), `missing ${field}`).toBe(true)
    }
  })

  test('sets the ready flag only after a full state exists', async ({ page }) => {
    const cdp = await page.context().newCDPSession(page)
    await cdp.send('Emulation.setFocusEmulationEnabled', { enabled: true })
    await page.goto('/index.html?p=B3')
    // this test navigates itself rather than calling boot(), so it has to open the door too
    await dismissIntro(page)
    await page.waitForFunction(() => window.__neoReady === true, null, { timeout: 60_000 })
    const s = await state(page)
    expect(s).toBeTruthy()
    expect(s.build).toBe('godot')
  })

  test('starts with the track already playing, and the objective and key list showing', async ({ page }) => {
    await boot(page, 'B4')
    // The soundtrack is no longer opt-in: it runs from load and the film is what keeps it off
    // the menu. A "starts silent" assertion here would now be asserting the old design.
    await page.waitForFunction(() => window.__neo.music === true, null, { timeout: 45_000 })
    const s = await state(page)
    expect(s.music).toBe(true)
    expect(s.objective).toBe('search')
    // `controls` is the opening instruction card now, and it only exists while she is asleep at
    // the fire; the alley spawn is awake, so there is nothing to show. roof.spec covers the card.
    expect(s.controls).toBe(false)
    expect(s.bag).toEqual([])
  })

  // Reports the numbers every other wait is derived from, on every run.
  //
  // This exists because six runs were spent discovering them one timeout at a time (#27-#32),
  // each failure looking like a product bug. Now a mismatch between the runner and the budget
  // is a line in the log — "boot 24.1 s, clock 0.11x" — instead of an inference from a
  // timeout two hours later. It asserts nothing about speed: a slow runner is not a failure,
  // it is a fact the waits need to know.
  test('reports the runner budget', async ({ page }) => {
    const t0 = Date.now()
    await boot(page, 'B0')          // boot() measures the clock rate on this page
    const bootMs = Date.now() - t0

    console.log(
      `runner budget: boot ${(bootMs / 1000).toFixed(1)} s, ` +
      `clock ${measuredClockRate().toFixed(2)}x, ` +
      `memory reveal allowed ${(BUDGET.memoryLines / 1000).toFixed(0)} s of game time`,
    )
    expect((await state(page)).v).toBe(1)
  })
})
