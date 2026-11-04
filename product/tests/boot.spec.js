import { test, expect } from '@playwright/test'
import { boot, state } from './helpers.js'

test.describe('the build boots', () => {
  test('loads without throwing and exposes the test surface', async ({ page }) => {
    await boot(page)

    const st = await state(page)
    expect(st.x).toBeCloseTo(0, 1)
    expect(st.z).toBeCloseTo(-5, 1)
    expect(st.bag).toEqual([])
    expect(st.doorOpen).toBe(false)
    expect(st.ended).toBe(false)
  })

  test('renders a canvas at the viewport size', async ({ page }) => {
    await boot(page)
    const box = await page.locator('canvas').boundingBox()
    expect(box.width).toBeGreaterThan(300)
    expect(box.height).toBeGreaterThan(300)
  })

  test('reports frame timings', async ({ page }) => {
    await boot(page)
    const perf = await page.evaluate(() => window.__neo.perf())
    expect(perf).toHaveProperty('fps')
    expect(perf).toHaveProperty('frameMs')
    expect(perf.draws).toBeGreaterThan(0)
  })
})

test('every texture the page asks for exists', async ({ page }) => {
  const missing = []
  page.on('response', (r) => {
    if (/\.png(\?|$)/.test(r.url()) && r.status() === 404) missing.push(r.url().split('/').pop())
  })
  await boot(page)
  await page.evaluate(() => window.__neo.step(1 / 60, 5))
  // nothing in the level should be a 404: a missing texture is a silent, invisible failure
  expect(missing, 'textures returned 404').toEqual([])
})
