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
