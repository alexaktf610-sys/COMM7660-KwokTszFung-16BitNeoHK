import { test, expect } from '@playwright/test'

// The opening sequence lives in the web shell, not in Godot, so it needs a test that reads
// the page rather than the game's published state.
//
// Three claims are checked: the title menu appears before anything else, the engine does not
// exist while the film is playing (that is what keeps the music out from under it), and the
// game is running and playing its track once the film ends.

test.describe('the intro sequence', () => {
  // this spec reads the shell, not the game clock: 6 minutes is generous, and a hang should
  // cost six of them rather than the whole 30-minute test budget (godot #71)
  test.setTimeout(360_000)
  test('menu, then the film, then the game with its music', async ({ page }) => {
    await page.goto('/index.html?p=intro&start=roof')

    // 1. the menu is up and the engine has not started
    await page.waitForSelector('#neo-intro', { timeout: 90_000 })
    expect(await page.evaluate(() => typeof window.__neo)).toBe('undefined')

    // 2. the film plays with the engine still absent.
    // The title menu is now its own document inside #neo-menu, so PLAY is a click in that frame;
    // the old #neo-start button only exists in exports made before the swap (the Pages artifact
    // the smoke job serves is one). Clicking #neo-start unconditionally waited for an element
    // that is not there, and the 30-minute test timeout is what ended the run.
    if (await page.evaluate(() => !!document.getElementById('neo-menu'))) {
      await page.frameLocator('#neo-menu').locator('[data-act="play"]').click({ timeout: 30_000 })
    } else {
      await page.click('#neo-start', { timeout: 30_000 })
    }
    await page.waitForFunction(
      () => {
        const v = document.querySelector('#neo-film video')
        return !!v && v.currentTime > 1.0
      },
      null,
      { timeout: 60_000 },
    )
    expect(await page.evaluate(() => typeof window.__neo)).toBe('undefined')

    // 3. skipping hands over to the game, which is then playing its track
    if (await page.evaluate(() => !!document.getElementById('neo-skip'))) {
      await page.click('#neo-skip', { timeout: 30_000 })
    }
    await page.waitForFunction(() => window.__neoReady === true, null, { timeout: 180_000 })
    await page.mouse.click(480, 300)
    await page.waitForTimeout(2500)
    const music = await page.evaluate(() => ({
      playing: window.__neo.music,
      pos: Number(window.__neo.musicPos),
      film: !!document.getElementById('neo-film'),
      menu: !!document.getElementById('neo-intro'),
    }))
    expect(music.film).toBe(false)
    expect(music.menu).toBe(false)
    // The track is started, and it starts only now. The playback *position* is deliberately
    // not asserted: a headless runner has no audio device, so the WebAudio clock stays at
    // zero even with the stream playing, and this leg would flake on CI for a reason that
    // has nothing to do with the game.
    expect(music.playing).toBe(true)
  })
})
