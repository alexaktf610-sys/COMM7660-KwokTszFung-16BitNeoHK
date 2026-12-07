import { test, expect, boot, state, tap, walkTo, logEvents, WALL_Z } from './helpers.js'

// The pilot's dominant finding, made testable.
//
// Across five sessions the vault was pressed 125 times and missed 80 of them, and every
// write-up says the same thing: a miss did nothing and said nothing, so it taught nothing
// (P1: 22 of 35 presses failed at a boundary the player cannot see; P5: 22 presses 5.5-9.6 m
// from a beam he could see; P2 and P4 pressed it from 4-9 m out).
//
// v0.2 answers that with a sentence naming the distance. These two tests are the reason the
// sentence is there: the first fails if the cue is not delivered, the second fails if the cue
// leaks into a press that actually vaulted.

test.describe('the miss cue', () => {
  test('a press short of the beam names the distance instead of doing nothing', async ({ page }) => {
    await boot(page, 'MC1')
    await walkTo(page, -8.0)             // six metres short of the beam at z -14
    await page.waitForTimeout(200)

    const before = await state(page)
    expect(before.hint).not.toMatch(/Nothing to vault/)

    await tap(page, 'Space')
    await page.waitForTimeout(200)
    const after = await state(page)

    // it did not vault, and it said something: both halves of the finding
    expect(after.vaulting).toBe(false)
    expect(after.hint).toMatch(/^Nothing to vault here — the beam is [\d.]+ m away\.$/)

    const attempts = (await logEvents(page)).filter((e) => e.name === 'vault_attempt')
    expect(attempts.length).toBeGreaterThan(0)
    const last = attempts[attempts.length - 1]
    expect(last.ok).toBe(false)
    expect(last.after_goal).toBe(false)
    // the number in the event is the number on screen
    expect(Math.abs(last.z - WALL_Z)).toBeGreaterThan(1.3)
    expect(Math.abs(last.z - WALL_Z)).toBeLessThanOrEqual(8.0)
  })

  test('inside reach the same press vaults and the cue stays silent', async ({ page }) => {
    await boot(page, 'MC2')
    await walkTo(page, WALL_Z + 0.7)
    // lean into the beam: SPACE is a jump unless the beam is really in reach
    await page.keyboard.down('w')
    await page.waitForTimeout(500)
    await page.keyboard.up('w')
    await page.waitForTimeout(120)

    await page.keyboard.down('Space')
    await page.waitForFunction((w) => window.__neo.z < w, WALL_Z - 0.5, { timeout: 30_000 })
    await page.keyboard.up('Space')
    await page.waitForTimeout(300)

    const after = await state(page)
    expect(after.z).toBeLessThan(WALL_Z)
    expect(after.hint).not.toContain('Nothing to vault')

    const attempts = (await logEvents(page)).filter((e) => e.name === 'vault_attempt')
    expect(attempts.length).toBeGreaterThan(0)
    expect(attempts[attempts.length - 1].ok).toBe(true)
  })
})
