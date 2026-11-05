import { test, expect } from '@playwright/test'
import { boot, state } from './helpers.js'

// ---------------------------------------------------------------------------
// Compatibility sweep.
//
// The pilot build was frozen on 9 November 2026 at 4f3463c. A defect found after
// participants started could not be fixed without invalidating the build they
// tested, so these checks were run by hand against the deployed v0.1 first.
//
// They are automated here for one reason: a manual sweep records that something
// was checked once. A spec records that the property holds on every commit from
// now on - including v0.2, which is where a regression would actually land.
//
// Every check below failed nothing when it was written. That is the point. They
// exist to stay green, not to be fixed.
// ---------------------------------------------------------------------------

const VIEWPORTS = [
  { width: 1440, height: 900 },
  { width: 1280, height: 720 },
  { width: 1024, height: 600 },
  { width: 900, height: 500 },
]

/** Boot with an init script, so the sabotage runs before any game code does. */
async function bootWith(page, init) {
  await page.addInitScript(init)
  await page.goto('/')
  await page.waitForFunction(() => Boolean(window.__neo), null, { timeout: 30_000 })
}

const BLOCK_STORAGE = () => {
  const deny = () => {
    throw new DOMException('The operation is insecure.', 'SecurityError')
  }
  const fake = {
    getItem: deny, setItem: deny, removeItem: deny, clear: deny, key: deny,
    get length() { return 0 },
  }
  Object.defineProperty(window, 'localStorage', { get: () => fake, configurable: true })
}

const QUOTA_EXCEEDED = () => {
  const store = {}
  const fake = {
    getItem: (k) => (k in store ? store[k] : null),
    setItem: () => { throw new DOMException('Quota exceeded', 'QuotaExceededError') },
    removeItem: (k) => { delete store[k] },
    clear: () => {},
    key: () => null,
    get length() { return Object.keys(store).length },
  }
  Object.defineProperty(window, 'localStorage', { get: () => fake, configurable: true })
}

const NO_OUTPUT_DEVICE = () => {
  HTMLMediaElement.prototype.play = function () {
    return Promise.reject(new DOMException('No available output device', 'NotAllowedError'))
  }
}

// ── storage ────────────────────────────────────────────────────────────────

test.describe('the game survives hostile storage', () => {
  test('Safari private mode — every localStorage call throws', async ({ page }) => {
    const errors = []
    page.on('pageerror', (e) => errors.push(String(e)))

    await bootWith(page, BLOCK_STORAGE)
    await page.evaluate(() => window.__neo.step(1 / 60, 2))

    const payload = await page.evaluate(() => window.__neo.events())
    // it degrades to an in-memory log, which is still exportable with Ctrl+E
    expect(payload.events.map((e) => e.name)).toContain('session_start')
    expect(errors, 'storage being unavailable must not throw into the page').toEqual([])
  })

  test('a full quota — reads work, writes throw', async ({ page }) => {
    const errors = []
    page.on('pageerror', (e) => errors.push(String(e)))

    await bootWith(page, QUOTA_EXCEEDED)
    await page.evaluate(() => window.__neo.step(1 / 60, 2))

    const payload = await page.evaluate(() => window.__neo.events())
    expect(payload.events.map((e) => e.name)).toContain('session_start')
    expect(errors).toEqual([])
  })

  test('no ?p= label — the session still runs, marked UNLABELLED', async ({ page }) => {
    await page.goto('/')
    await page.waitForFunction(() => Boolean(window.__neo), null, { timeout: 30_000 })

    const payload = await page.evaluate(() => window.__neo.events())
    expect(payload.sessionId).toBe('UNLABELLED')
    expect(payload.events.length).toBeGreaterThan(0)
  })
})

// ── layout ─────────────────────────────────────────────────────────────────

for (const vp of VIEWPORTS) {
  test(`the memory overlay fits ${vp.width}x${vp.height}`, async ({ page }) => {
    await page.setViewportSize(vp)
    await boot(page)
    await page.evaluate(() => {
      window.__neo.teleport(1.9, -25)
      window.__neo.take()
      window.__neo.step(0.05, 30)
    })

    const card = await page.evaluate(() => {
      const el = document.querySelector('#memory > *')
      if (!el) return null
      const b = el.getBoundingClientRect()
      return { top: b.top, bottom: b.bottom, left: b.left, right: b.right }
    })

    expect(card, 'the overlay should render a card').not.toBeNull()
    expect(card.top).toBeGreaterThanOrEqual(-1)
    expect(card.left).toBeGreaterThanOrEqual(-1)
    expect(card.bottom).toBeLessThanOrEqual(vp.height + 1)
    expect(card.right).toBeLessThanOrEqual(vp.width + 1)
  })

  test(`the bag panel fits ${vp.width}x${vp.height}`, async ({ page }) => {
    await page.setViewportSize(vp)
    await boot(page)
    await page.evaluate(() => {
      window.__neo.teleport(1.9, -25)
      window.__neo.take()
      window.__neo.step(0.05, 30)
      window.__neo.closeMemory()
    })
    await page.evaluate(() => window.__neo.openBag())
    await page.waitForTimeout(200)

    const card = await page.evaluate(() => {
      const screen = document.querySelector('#bagscreen')
      const el = screen && screen.querySelector('div')
      if (!el) return null
      const b = el.getBoundingClientRect()
      return { top: b.top, bottom: b.bottom, left: b.left, right: b.right }
    })

    expect(card, 'the bag should render a card').not.toBeNull()
    expect(card.top).toBeGreaterThanOrEqual(-1)
    expect(card.left).toBeGreaterThanOrEqual(-1)
    expect(card.bottom).toBeLessThanOrEqual(vp.height + 1)
    expect(card.right).toBeLessThanOrEqual(vp.width + 1)
  })
}

// ── audio ──────────────────────────────────────────────────────────────────

test('a rejected play() does not claim the music started', async ({ page }) => {
  const errors = []
  page.on('pageerror', (e) => errors.push(String(e)))

  await bootWith(page, NO_OUTPUT_DEVICE)
  await page.evaluate(() => window.__neo.step(1 / 60, 2))

  await page.keyboard.press('m')
  await page.waitForTimeout(400)

  const audio = await page.evaluate(() => window.__neo.state().audio)
  // the bug this guards: play() rejects, the fade still runs, and the state
  // reports volume 0.34 while the track is silent
  expect(audio.started).toBe(false)
  expect(audio.volume).toBe(0)
  expect(audio.error).toBeTruthy()

  // and the game still takes input
  const before = await page.evaluate(() => window.__neo.state().z)
  await page.evaluate(() => window.__neo.hold('KeyW', 1 / 60, 30))
  const after = await page.evaluate(() => window.__neo.state().z)
  expect(after).not.toBe(before)
  expect(errors).toEqual([])
})

// ── reload ─────────────────────────────────────────────────────────────────

test('a refresh mid-memory leaves the run completable', async ({ page }) => {
  await boot(page)
  await page.evaluate(() => {
    window.__neo.teleport(1.9, -25)
    window.__neo.take()
    window.__neo.step(0.05, 20)
  })

  await page.reload()
  await page.waitForFunction(() => Boolean(window.__neo), null, { timeout: 30_000 })

  // everything in the run is in memory, so it starts again from spawn - which is
  // recoverable. What is NOT clean is the event log: it keeps the abandoned
  // fragment, so two session_start events end up with no `ended` between them.
  // That is a known limitation, recorded in evidence/pilot/README.md, not a
  // property to assert - a test that passed on it would enshrine the defect.
  await page.evaluate(() => {
    window.__neo.teleport(1.9, -25)
    window.__neo.take()
    window.__neo.step(0.1, 60)
    window.__neo.closeMemory()
  })

  const st = await state(page)
  expect(st.bag).toContain('locket')
  expect(st.doorOpen).toBe(true)
})

test('a refresh is visible in the log as more than one session_start', async ({ page }) => {
  await boot(page)
  await page.reload()
  await page.waitForFunction(() => Boolean(window.__neo), null, { timeout: 30_000 })

  const names = await page.evaluate(() => window.__neo.events().events.map((e) => e.name))
  // This is a contract with the analysis, not a claim the behaviour is right.
  // The observation sheet tells the analyst to read only the events after the last
  // session_start. If v0.2 changes how a reload is logged - a page_reload event, or
  // clearing the abandoned run - this test SHOULD fail, because the instruction on
  // the sheet would then be wrong. Update the instruction, then this test.
  expect(names.filter((n) => n === 'session_start').length).toBeGreaterThan(1)
  expect(names).not.toContain('ended')
})
