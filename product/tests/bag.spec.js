import { test, expect } from '@playwright/test'
import { boot, state, takeTheLocket, finishMemory } from './helpers.js'

test.describe('the bag', () => {
  test('I opens an empty bag and says so', async ({ page }) => {
    await boot(page)
    await page.keyboard.press('i')
    const st = await page.evaluate(() => {
      window.__neo.step(1 / 60, 2)
      return window.__neo.state()
    })
    expect(st.bagScreen.open).toBe(true)
    expect(st.bagScreen.items).toEqual([])
    await expect(page.locator('#bagscreen .empty-note')).toHaveText('Empty.')
  })

  test('I closes it again', async ({ page }) => {
    await boot(page)
    await page.keyboard.press('i')
    await page.keyboard.press('i')
    const st = await page.evaluate(() => {
      window.__neo.step(1 / 60, 2)
      return window.__neo.state()
    })
    expect(st.bagScreen.open).toBe(false)
  })

  test('after the memory the locket is in the bag', async ({ page }) => {
    await boot(page)
    await takeTheLocket(page)
    await finishMemory(page)
    await page.keyboard.press('i')
    const st = await page.evaluate(() => {
      window.__neo.step(1 / 60, 2)
      return window.__neo.state()
    })
    expect(st.bagScreen.open).toBe(true)
    expect(st.bagScreen.items).toEqual(['locket'])
    await expect(page.locator('#bagscreen .slot.filled')).toHaveCount(1)
    await expect(page.locator('#bagscreen .count')).toHaveText('Capacity 1/12')
  })

  test('the locket fills the detail pane when selected', async ({ page }) => {
    await boot(page)
    await takeTheLocket(page)
    await finishMemory(page)
    await page.keyboard.press('i')

    // it is selected by default, so the pane is already populated
    const st = await state(page)
    expect(st.bagScreen.selected).toBe('locket')
    await expect(page.locator('#bagscreen .detail h3')).toHaveText('Jade locket')
    await expect(page.locator('#bagscreen .detail .desc')).toContainText('給豆豆')
    await expect(page.locator('#bagscreen .detail .art img')).toBeVisible()
  })

  test('movement pauses while the bag is open', async ({ page }) => {
    await boot(page)
    const before = (await state(page)).z
    await page.evaluate(() => window.__neo.openBag())
    const moved = await page.evaluate(() => {
      window.__neo.hold('KeyW', 1 / 60, 40)
      return window.__neo.state().z
    })
    expect(moved).toBeCloseTo(before, 2)
  })
})
