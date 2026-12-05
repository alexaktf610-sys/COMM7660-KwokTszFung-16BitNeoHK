import { test } from '@playwright/test'
import { boot, state } from './helpers.js'

test('SPAWN in town lands', async ({ page }) => {
  await boot(page, 'S1', '&awake&hint=0&spawn=56,-58&dbg=1')
  for (let i = 0; i < 6; i++) {
    const s = await state(page)
    console.log(`S ${i} x=${Number(s.x).toFixed(1)} y=${Number(s.py).toFixed(2)} z=${Number(s.z).toFixed(1)}`)
    await page.waitForTimeout(700)
  }
  await page.screenshot({ path: '/tmp/town_land.png' })
})
