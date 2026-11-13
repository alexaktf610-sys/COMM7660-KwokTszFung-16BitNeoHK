import { test, expect, boot, state, walkToXZ } from './helpers.js'
import { BUDGET } from './budget.js'

// Smoke the *served* artifact.
//
// This file answers one question: does the build the pipeline uploaded — served from a
// directory other than the one it was exported into — actually boot and run? That is the
// half a local export cannot claim.
//
// It is deliberately NOT a second playthrough. `loop.spec` walks the level end to end in
// the job that exported it; repeating that here cost ~20 minutes of a 60-minute job to
// re-prove something already green one job earlier, and when the two harnesses drifted the
// duplicate failed rather than the original (godot #32, #37, #38).
//
// This file also used to carry its own walk/tap/stop helpers, which made it a second
// harness with its own rules — it failed three separate times for fixes the suite's helpers
// already had: a door funnel it never inherited, waits sized for a laptop, a key protocol it
// did not know about. It now imports them, so the repository has one set of movement rules.
//
// Runs only when SMOKE_URL is set — the CI smoke job, or a deployment check.

const URL = process.env.SMOKE_URL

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

  test('boots from the served path and exposes the bridge', async ({ page }) => {
    const errors = []
    page.on('pageerror', (e) => errors.push(String(e)))

    await boot(page, 'K1')
    const s = await state(page)
    expect(s.build).toBe('godot')
    expect(s.v).toBe(1)
    expect(s.z, 'the alley spawn').toBeLessThan(-2)
    expect(errors, 'the served page threw on load').toEqual([])
  })

  test('the world runs and the state keeps publishing', async ({ page }) => {
    await boot(page, 'K2')
    const a = await state(page)

    // A few metres, not a playthrough: the point is that the wasm executes and the game
    // loop advances from the served files. Everything beyond that is asserted once, in
    // the job that owns the level.
    await walkToXZ(page, 0, -8.5)
    const b = await state(page)

    expect(b.z).toBeLessThan(a.z - 1.0)
    expect(b.t).toBeGreaterThan(a.t)
    expect(b.health).toBeGreaterThan(0)
  })
})
