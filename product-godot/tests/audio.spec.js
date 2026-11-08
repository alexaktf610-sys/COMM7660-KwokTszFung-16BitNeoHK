import { test, expect, boot, state, tap } from './helpers.js'

// These tests wait for the fade to land rather than sleeping a fixed time. Under a
// software renderer the frame rate is low enough that 2.6 s of wall clock is not 2.6 s
// of tween — a fixed sleep asserted a volume the game had not reached yet, and failed
// at -21.3 dB with nothing wrong but the test's assumption.

const LEVEL_MIN = -10.5 // 0.34 linear is -9.4 dB
const LEVEL_MAX = -8.5

test.describe('audio', () => {
  test('is silent until asked', async ({ page }) => {
    await boot(page, 'A1')
    const s = await state(page)
    expect(s.music).toBe(false)
    expect(s.musicPos).toBe(0)
    expect(s.musicVol).toBeLessThan(-40)
  })

  test('M starts it at the level, after the fade', async ({ page }) => {
    await boot(page, 'A2')
    await tap(page, 'm')

    await page.waitForFunction(
      (min) => window.__neo.music === true && window.__neo.musicVol > min,
      LEVEL_MIN,
      { timeout: 45_000 },
    )

    const s = await state(page)
    expect(s.music).toBe(true)
    expect(s.musicVol).toBeLessThan(LEVEL_MAX)
    expect(s.musicPos).toBeGreaterThan(0.5)
  })

  test('M pauses without losing the position, and resumes from it', async ({ page }) => {
    await boot(page, 'A3')
    await tap(page, 'm')
    await page.waitForFunction(
      (min) => window.__neo.music === true && window.__neo.musicVol > min,
      LEVEL_MIN,
      { timeout: 45_000 },
    )
    const playing = await state(page)

    await tap(page, 'm')
    await page.waitForFunction(() => window.__neo.music === false, null, { timeout: 30_000 })

    const paused = await state(page)
    expect(paused.musicPos).toBeGreaterThanOrEqual(playing.musicPos - 0.3)

    await tap(page, 'm')
    await page.waitForFunction(() => window.__neo.music === true, null, { timeout: 30_000 })

    const resumed = await state(page)
    // resumed, not restarted
    expect(resumed.musicPos).toBeGreaterThan(paused.musicPos)
  })
})
