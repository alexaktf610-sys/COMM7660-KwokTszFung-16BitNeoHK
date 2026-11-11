import { test, expect, boot, state, SPAWN_Z } from './helpers.js'

const REQUIRED = [
  'v', 'build',
  'x', 'y', 'z', 'heading', 'vaulting', 'canVault',
  'nearRelic', 'relicX', 'relicZ',
  'relicTaken', 'loot', 'doorOpen', 'ended', 't',
  'bag', 'bagOpen', 'bagSelected',
  'memoryOpen', 'memoryLine',
  'objective', 'controls',
  'music', 'musicPos', 'musicVol',
  'events', 'session',
]

test.describe('the Godot build boots', () => {
  test('publishes a ready scene at the spawn point', async ({ page }) => {
    await boot(page, 'B1')
    const s = await state(page)
    expect(s.build).toBe('godot')
    expect(s.v).toBe(1)
    expect(s.session).toBe('B1')
    expect(s.z).toBeCloseTo(SPAWN_Z, 1)
    expect(s.ended).toBe(false)
  })

  test('publishes every field the suite relies on', async ({ page }) => {
    await boot(page, 'B2')
    const s = await state(page)
    for (const field of REQUIRED) {
      expect(Object.prototype.hasOwnProperty.call(s, field), `missing ${field}`).toBe(true)
    }
  })

  test('sets the ready flag only after a full state exists', async ({ page }) => {
    const cdp = await page.context().newCDPSession(page)
    await cdp.send('Emulation.setFocusEmulationEnabled', { enabled: true })
    await page.goto('/index.html?p=B3')
    await page.waitForFunction(() => window.__neoReady === true, null, { timeout: 60_000 })
    const s = await state(page)
    expect(s).toBeTruthy()
    expect(s.build).toBe('godot')
  })

  test('starts silent, with the objective and the key list showing', async ({ page }) => {
    await boot(page, 'B4')
    const s = await state(page)
    expect(s.music).toBe(false)
    expect(s.musicVol).toBeLessThan(-40)
    expect(s.objective).toBe('search')
    expect(s.controls).toBe(true)
    expect(s.bag).toEqual([])
  })
})
