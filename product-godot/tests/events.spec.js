import {
  test, expect, boot, state, tap, walkTo, waitField, waitLine, logEvents,
  WALL_Z, RELIC_Z,
} from './helpers.js'

// The dictionary in evaluation/event-dictionary.md is the contract. If a name changes
// here without changing there, a finding in the pilot write-up silently disappears.
const REQUIRED_NAMES = [
  'session_start',
  'vault_attempt',
  'relic_taken',
  'memory_open',
  'memory_line',
  'memory_closed',
  'door_opened',
]

test.describe('the event log', () => {
  test('a full run writes the dictionary\'s names, with the numbers the write-up needs',
    async ({ page }) => {
      await boot(page, 'E1')

      await walkTo(page, WALL_Z + 0.7)
      await tap(page, 'Space')
      await page.waitForTimeout(900)
      await walkTo(page, RELIC_Z + 0.6)
      await tap(page, 'f')
      await waitField(page, 'memoryOpen', true, 15_000)
      await waitLine(page, 1, 90_000)
      await tap(page, 'e')
      await waitField(page, 'memoryOpen', false, 15_000)
      await walkTo(page, -30.8)
      await waitField(page, 'doorOpen', true, 10_000)

      const events = await logEvents(page)
      const names = events.map((e) => e.name)

      for (const name of REQUIRED_NAMES) {
        expect(names, `missing ${name}`).toContain(name)
      }

      const closed = events.find((e) => e.name === 'memory_closed')
      expect(typeof closed.at).toBe('number')
      expect(closed.revealed).toBeGreaterThanOrEqual(1)
      expect(closed.revealed).toBeLessThanOrEqual(8)

      const relic = events.find((e) => e.name === 'relic_taken')
      expect(relic.z).toBeLessThan(0)

      const vault = events.find((e) => e.name === 'vault_attempt')
      expect(vault.ok).toBe(true)

      // time is milliseconds since boot, and it only goes up
      const ts = events.map((e) => e.t)
      expect(ts).toEqual([...ts].sort((a, b) => a - b))
    })

  test('the session label comes from ?p=', async ({ page }) => {
    await boot(page, 'E2')
    expect((await state(page)).session).toBe('E2')
    const stored = await page.evaluate(() => JSON.parse(localStorage.getItem('neo16.events')))
    expect(stored.sessionId).toBe('E2')
  })
})
