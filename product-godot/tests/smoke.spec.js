import { test, expect } from '@playwright/test'

// The served smoke test.
//
// It runs against a build that has been served from a directory other than the one it
// was exported into — the CI artifact on a runner, and the Pages URL after v0.2. That
// is the difference between "the files exist" and "the thing boots when fetched", and
// it is the half a local run cannot claim.
//
// Skipped unless SMOKE_URL is set, so `npx playwright test` stays hermetic.

const URL = process.env.SMOKE_URL

test.describe('the served build', () => {
  test.skip(!URL, 'no SMOKE_URL set — local run')

  test('serves the page and every file it asks for', async ({ request }) => {
    const res = await request.get(URL)
    expect(res.status()).toBe(200)

    const body = await res.text()
    expect(body).toContain('16-Bit Neo HK')
    expect(body).toContain('id="canvas"')

    // The shell names its payload. A 404 here is a broken deploy; a slow one is a
    // different problem, and this test should not confuse them.
    for (const file of ['index.js', 'index.wasm', 'index.pck']) {
      const r = await request.get(new global.URL(file, URL).toString())
      expect(r.status(), `${file} status`).toBe(200)
      expect(Number(r.headers()['content-length'] ?? 0), `${file} size`).toBeGreaterThan(1000)
    }
  })

  test('boots and exposes the bridge', async ({ page }) => {
    const errors = []
    page.on('pageerror', (e) => errors.push(String(e)))

    const cdp = await page.context().newCDPSession(page)
    await cdp.send('Emulation.setFocusEmulationEnabled', { enabled: true })

    await page.goto(URL, { waitUntil: 'load' })
    await page.waitForFunction(() => window.__neoReady === true, null, { timeout: 90_000 })

    const s = await page.evaluate(() => window.__neo)
    expect(s.build).toBe('godot')
    expect(s.v).toBe(1)
    expect(errors, 'the served page threw on load').toEqual([])
  })

  test('the core loop completes from the served build', async ({ page }) => {
    const cdp = await page.context().newCDPSession(page)
    await cdp.send('Emulation.setFocusEmulationEnabled', { enabled: true })

    await page.goto(URL, { waitUntil: 'load' })
    await page.waitForFunction(() => window.__neoReady === true, null, { timeout: 90_000 })

    const S = () => page.evaluate(() => window.__neo)
    const walk = async (z) => {
      await page.keyboard.down('w')
      for (let i = 0; i < 300; i++) {
        if ((await S()).z <= z) break
        await page.waitForTimeout(70)
      }
      await page.keyboard.up('w')
      await page.waitForTimeout(200)
    }
    const tap = async (key) => {
      await page.keyboard.down(key)
      await page.waitForTimeout(90)
      await page.keyboard.up(key)
      await page.waitForTimeout(140)
    }

    await walk(-13.3)
    await tap('Space')
    await page.waitForTimeout(900)
    await walk(-23.8)
    await tap('f')
    await page.waitForFunction(() => window.__neo.relicTaken === true, null, { timeout: 10_000 })
    await page.waitForFunction(() => window.__neo.memoryOpen === true, null, { timeout: 10_000 })
    await tap('e')
    await page.waitForFunction(() => window.__neo.memoryOpen === false, null, { timeout: 10_000 })
    await walk(-30.8)
    await page.waitForFunction(() => window.__neo.doorOpen === true, null, { timeout: 15_000 })

    await page.keyboard.down('w')
    for (let i = 0; i < 300; i++) {
      if ((await S()).ended) break
      await page.waitForTimeout(70)
    }
    await page.keyboard.up('w')

    const end = await S()
    expect(end.ended).toBe(true)
    expect(end.bag).toContain('locket')
  })
})
