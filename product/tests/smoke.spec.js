import { test, expect } from '@playwright/test'

// The deployed smoke test. Runs against the live Pages URL, not a local server:
// it proves the artifact that was published actually boots, which a passing unit
// suite against dist/ does not.
//
// Skipped unless SMOKE_URL is set, so `npm test` locally stays hermetic.

const URL = process.env.SMOKE_URL

test.describe('the deployed build', () => {
  test.skip(!URL, 'no SMOKE_URL set - local run')

  test('serves the page', async ({ request }) => {
    const res = await request.get(URL)
    expect(res.status()).toBe(200)
    const body = await res.text()
    // the canvas is created by Three.js at runtime, so the served HTML carries the
    // title and the bundle, not the element itself
    expect(body).toContain('16-Bit Neo HK')
    expect(body).toMatch(/<script[^>]+src="\.\//)
  })

  test('boots and exposes the test surface', async ({ page }) => {
    const errors = []
    page.on('pageerror', (e) => errors.push(String(e)))

    await page.goto(URL, { waitUntil: 'networkidle' })
    await page.waitForFunction(() => Boolean(window.__neo), null, { timeout: 30_000 })

    const st = await page.evaluate(() => window.__neo.state())
    expect(st.bag).toEqual([])
    expect(st.doorOpen).toBe(false)
    expect(errors, 'the deployed page threw on load').toEqual([])
  })

  test('the core loop still completes from the deployed build', async ({ page }) => {
    await page.goto(URL, { waitUntil: 'networkidle' })
    await page.waitForFunction(() => Boolean(window.__neo), null, { timeout: 30_000 })

    const st = await page.evaluate(() => {
      window.__neo.teleport(0, -19)
      window.__neo.step(1 / 60, 5)
      window.__neo.hold('KeyW', 1 / 60, 60)
      window.__neo.take()            // F is required since v0.1
      window.__neo.step(0.1, 250)
      window.__neo.closeMemory()
      window.__neo.step(0.1, 10)
      window.__neo.teleport(0, -31)
      window.__neo.hold('KeyW', 1 / 60, 120)
      return window.__neo.state()
    })

    expect(st.bag).toEqual(['locket'])
    expect(st.doorOpen).toBe(true)
    expect(st.ended).toBe(true)
  })
})
