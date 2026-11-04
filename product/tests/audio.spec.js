import { test, expect } from '@playwright/test'
import { boot, state } from './helpers.js'

// Playback itself cannot be asserted here: headless Chrome pauses background media
// and rejects play() with AbortError, so a "did it start" test would fail in CI for
// reasons that have nothing to do with the build. These check the wiring and the
// asset, which is what can break.

test.describe('the soundtrack', () => {
  test('the track is served', async ({ request }) => {
    const res = await request.get('/assets/retro-dreamscape.mp3', { method: 'HEAD' })
    expect(res.status()).toBe(200)
    expect(res.headers()['content-type']).toContain('audio/mpeg')
    expect(Number(res.headers()['content-length'])).toBeGreaterThan(1_000_000)
  })

  test('it is configured to loop and does not preload', async ({ page }) => {
    await boot(page)
    const a = await state(page)
    expect(a.audio.track).toBe('assets/retro-dreamscape.mp3')
    expect(a.audio.loop).toBe(true)
    // nothing is downloaded until the first gesture
    expect(a.audio.readyState).toBe(0)
    expect(a.audio.started).toBe(false)
  })

  test('it starts silent, and M turns it on and off', async ({ page }) => {
    await boot(page)
    // music is opt-in: nothing plays until asked for
    expect((await state(page)).audio.muted).toBe(true)

    await page.keyboard.press('m')
    expect((await state(page)).audio.muted).toBe(false)

    await page.keyboard.press('m')
    expect((await state(page)).audio.muted).toBe(true)
  })
})
