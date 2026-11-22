import { test, expect, boot, state, tap } from './helpers.js'

// The soundtrack now starts on load — the opening film is what keeps it off the menu, so
// there is no "press M to start" step left to test. What is left is that it is playing, at
// the level, and that M mutes and unmutes without losing the position.
//
// These wait for the fade to land rather than sleeping a fixed time: under a software
// renderer the frame rate is low enough that 2.6 s of wall clock is not 2.6 s of tween.

const LEVEL_MIN = -10.5 // 0.34 linear is -9.4 dB
const LEVEL_MAX = -8.5

test.describe('audio', () => {
  test('plays from the moment the game is up', async ({ page }) => {
    await boot(page, 'B1')

    await page.waitForFunction((min) => window.__neo.music === true && window.__neo.musicVol > min,
      LEVEL_MIN, { timeout: 45_000 })

    const s = await state(page)
    expect(s.music).toBe(true)
    expect(s.musicVol).toBeLessThan(LEVEL_MAX)
  })

  test('M mutes it and keeps the position', async ({ page }) => {
    await boot(page, 'B2')
    await page.waitForFunction((min) => window.__neo.music === true && window.__neo.musicVol > min,
      LEVEL_MIN, { timeout: 45_000 })
    const playing = await state(page)

    await tap(page, 'm')
    await page.waitForFunction(() => window.__neo.music === false, null, { timeout: 30_000 })
    const muted = await state(page)

    // paused, not rewound
    expect(muted.musicPos).toBeGreaterThanOrEqual(playing.musicPos - 0.3)

    await tap(page, 'm')
    await page.waitForFunction(() => window.__neo.music === true, null, { timeout: 30_000 })
    const resumed = await state(page)

    expect(resumed.music).toBe(true)
    // A runner with no audio device never advances the stream clock, so the position is only
    // meaningful where it moved in the first place.
    if (playing.musicPos > 0.5) {
      expect(resumed.musicPos).toBeGreaterThan(muted.musicPos)
    }
  })

  test('footsteps stay audible when the music is muted', async ({ page }) => {
    await boot(page, 'B3')
    await tap(page, 'm')                         // mute the music
    await page.waitForFunction(() => window.__neo.music === false, null, { timeout: 30_000 })

    // read while the key is still down: the field clears the moment she stops
    await page.keyboard.down('w')
    await page.waitForTimeout(900)
    const s = await state(page)
    await page.keyboard.up('w')
    expect(s.steps).toBe('walk')
  })
})
