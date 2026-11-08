import {
  test, expect, boot, state, tap, walkTo, waitField, takeLocket, WALL_Z, RELIC_Z,
} from './helpers.js'

test.describe('the bag', () => {
  test('opens empty at the start of a run', async ({ page }) => {
    await boot(page, 'K1')
    await tap(page, 'i')
    await waitField(page, 'bagOpen', true, 5_000)

    const s = await state(page)
    expect(s.bag).toEqual([])
    expect(s.bagSelected).toBe('')
  })

  test('shows the locket afterwards, and Esc closes it', async ({ page }) => {
    await boot(page, 'K2')
    await takeLocket(page)
    await tap(page, 'e')
    await waitField(page, 'memoryOpen', false, 15_000)

    await tap(page, 'i')
    await waitField(page, 'bagOpen', true, 5_000)
    let s = await state(page)
    expect(s.bag).toEqual(['locket'])
    expect(s.bagSelected).toBe('locket')

    await tap(page, 'Escape')
    await waitField(page, 'bagOpen', false, 5_000)

    // and the world is hers again
    const z0 = (await state(page)).z
    await page.keyboard.down('w')
    await page.waitForTimeout(700)
    await page.keyboard.up('w')
    await page.waitForTimeout(200)
    expect((await state(page)).z).toBeLessThan(z0)
  })

  test('freezes the world while it is open', async ({ page }) => {
    await boot(page, 'K3')
    await tap(page, 'i')
    await waitField(page, 'bagOpen', true, 5_000)

    const z0 = (await state(page)).z
    await page.keyboard.down('w')
    await page.waitForTimeout(900)
    await page.keyboard.up('w')
    await page.waitForTimeout(200)

    const z1 = (await state(page)).z
    expect(Math.abs(z1 - z0)).toBeLessThan(0.05)
  })
})
