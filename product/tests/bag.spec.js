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
    expect(st.bagPanel.open).toBe(true)
    expect(st.bagPanel.items).toEqual([])
    await expect(page.locator('#bagpanel .empty')).toHaveText('Nothing yet.')
  })

  test('I closes it again', async ({ page }) => {
    await boot(page)
    await page.keyboard.press('i')
    await page.keyboard.press('i')
    const st = await page.evaluate(() => {
      window.__neo.step(1 / 60, 2)
      return window.__neo.state()
    })
    expect(st.bagPanel.open).toBe(false)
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
    expect(st.bagPanel.open).toBe(true)
    expect(st.bagPanel.items).toEqual(['locket'])
    await expect(page.locator('#bagpanel .row .name')).toHaveText('Jade locket')
  })

  test('the locket can be looked at closely, and put back', async ({ page }) => {
    await boot(page)
    await takeTheLocket(page)
    await finishMemory(page)
    await page.keyboard.press('i')
    await page.locator('#bagpanel .row').click()
    expect((await state(page)).bagPanel.looking).toBe('locket')

    await page.keyboard.press('i')
    const st = await page.evaluate(() => {
      window.__neo.step(1 / 60, 2)
      return window.__neo.state()
    })
    expect(st.bagPanel.looking).toBe(null)
    expect(st.bagPanel.open).toBe(true) // back to the list, not out of the bag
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
