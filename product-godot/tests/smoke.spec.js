import { test, expect } from '@playwright/test'
import { BUDGET } from './budget.js'

// The served smoke test.
//
// It runs against a build that has been served from a directory other than the one it
// was exported into — the CI artifact on a runner, and the Pages URL after v0.2. That
// is the difference between "the files exist" and "the thing boots when fetched", and
// it is the half a local run cannot claim.
//
// Skipped unless SMOKE_URL is set, so `npx playwright test` stays hermetic.

const URL = process.env.SMOKE_URL
// `URL` is undefined in a local run — this spec skips itself without SMOKE_URL — so the
// append has to be guarded, or collection throws at import and the *whole* suite reports
// zero tests with a TypeError that looks like a path problem.
const TEST_URL = !URL ? URL : URL.includes('?') ? `${URL}&aa=0` : `${URL}?aa=0`

// The smoke job has a 20-minute ceiling; three tests against a served build on a runner
// that renders at a tenth of real time need room, not 300 s.
test.describe.configure({ timeout: BUDGET.fullRun })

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

    await page.goto(TEST_URL, { waitUntil: 'load' })
    await page.waitForFunction(() => window.__neoReady === true, null, { timeout: BUDGET.boot })

    const s = await page.evaluate(() => window.__neo)
    expect(s.build).toBe('godot')
    expect(s.v).toBe(1)
    expect(errors, 'the served page threw on load').toEqual([])
  })

  test('the core loop completes from the served build', async ({ page }) => {
    const cdp = await page.context().newCDPSession(page)
    await cdp.send('Emulation.setFocusEmulationEnabled', { enabled: true })

    await page.goto(TEST_URL, { waitUntil: 'load' })
    await page.waitForFunction(() => window.__neoReady === true, null, { timeout: BUDGET.boot })

    const S = () => page.evaluate(() => window.__neo)
    // Driven from the page, not from CDP key events.
    //
    // This file kept its own helpers and its own 10 s waits, and on the runner that was the
    // last wall standing (#32: every other test green, this one timing out 10 s after the
    // F press). A key release there costs a round trip of seconds, so each leg here is
    // handed to the build: __neoKeysSet holds it, __neoStopAt says where to stop, and the
    // waits are in-page and sized like the ones in helpers.js.
    const keys = (k) => page.evaluate((v) => window.__neoKeysSet(v), k)
    const stopAt = (z) => page.evaluate((v) => window.__neoStopAt(v), z)
    const press = (n) => page.evaluate((v) => window.__neoAction(v), n)
    const wait = (fn, arg, timeout) => page.waitForFunction(fn, arg, { timeout })

    const walkTo = async (z) => {
      await stopAt(z)
      await keys('w')
      try {
        await wait((t) => window.__neo.z <= t, z, BUDGET.leg)
      } finally {
        await keys('')
        await stopAt(null)
      }
      await page.waitForTimeout(200)
    }

    await walkTo(-13.3)
    await press('space')
    await wait(() => window.__neo.z < -14.4, null, BUDGET.leg)

    await walkTo(-23.8)
    await keys('d')
    try {
      await wait(() => window.__neo.nearRelic === true, null, BUDGET.leg)
    } finally {
      await keys('')
    }

    await press('f')
    await wait(() => window.__neo.relicTaken === true, null, BUDGET.leg)
    await wait(() => window.__neo.memoryOpen === true, null, BUDGET.leg)
    await press('e')
    await wait(() => window.__neo.memoryOpen === false, null, BUDGET.leg)

    await walkTo(-30.8)
    await wait(() => window.__neo.doorOpen === true, null, BUDGET.field)

    // Drive into the wall rather than at a coordinate: the opening is 2.6 m wide, the
    // locket leaves her against the east wall, and holding a bare `w` there presses into
    // the frame beside the door forever — the same fault `passTheDoor` exists for, which
    // this file never inherited until it timed out 480 s on it.
    const atDoor = await S()
    const lateral = atDoor.x > 0.4 ? 'a' : atDoor.x < -0.4 ? 'd' : ''
    await keys('w' + lateral)
    try {
      await wait(() => window.__neo.ended === true, null, BUDGET.leg)
    } finally {
      await keys('')
    }

    const end = await S()
    expect(end.ended).toBe(true)
    expect(end.bag).toContain('locket')
  })
})
