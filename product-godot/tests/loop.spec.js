import { BUDGET } from './budget.js'
import {
  test, expect, boot, state, tap, walkTo, waitField, waitLine, logEvents, waitGame,
  WALL_Z, RELIC_Z, walkUntil, strafeTo, takeLocket, crossWall, passTheDoor
} from './helpers.js'

// This file plays the whole level in one test, and it is the only one that does. Boot alone
// is 1.4 s here and 24 s on the runner — a 15x multiplier — so 35 s of game time is about
// nine minutes of wall clock there, against a 300 s default that then fires *during* a
// page call and reads exactly like a wedged browser (#28, #29). Fifteen minutes, and the
// 90-minute job cap still holds.
test.describe.configure({ timeout: BUDGET.fullRun })

test.describe('the core loop', () => {
  test('runs from spawn to the far side', async ({ page }) => {
    await boot(page, 'L1')

    // the wall stops her, the vault carries her over
    await walkTo(page, WALL_Z + 0.7)
    const atWall = await state(page)
    expect(atWall.z).toBeGreaterThan(WALL_Z)

    await crossWall(page)
    // Wait for the outcome, not for `vaulting` to be observed true. The arc lasts half a
    // second and a page rendering at 2 fps evaluates a waitForFunction once per frame,
    // so the flag can rise and fall between two polls — the vault happens, the test
    // never sees it, and the failure reads as "the vault did not fire".
    //
    // crossWall returns the moment she is past the wall, which can be mid-arc, so the flag
    // is still true here for the rest of the 0.5 s. Wait for the arc to finish — bounded, so
    // a vault that never completes still fails — and then assert what the wait proved.
    const landed = await waitGame(page, () => window.__neo.vaulting === false, null, 1500)
    expect(landed).toBe(true)
    expect((await state(page)).vaulting).toBe(false)

    // the locket
    await takeLocket(page)

    // the memory, all eight lines
    await waitField(page, 'memoryOpen', true, 15_000)
    await waitLine(page, 7)   // the default, sized for a slow runner
    await tap(page, 'e')
    await waitField(page, 'memoryOpen', false, 15_000)

    // the gate, and the far side. Back to the centre line first: the opening is 2.6 m
    // wide, and the locket leaves the player against the east wall.
    await strafeTo(page, 0)
    await walkTo(page, -30.8)
    await waitField(page, 'doorOpen', true, 10_000)
    await passTheDoor(page)
    await waitField(page, 'ended', true, 10_000)

    const end = await state(page)
    expect(end.bag).toContain('locket')
    expect(end.objective).toBe('leave')

    // and it keeps publishing after the ending: a frozen snapshot is indistinguishable
    // from a run that never finished
    await page.waitForTimeout(700)
    expect((await state(page)).t).toBeGreaterThan(end.t)
  })

  test('the memory can be dismissed at the first line', async ({ page }) => {
    await boot(page, 'L2')
      await takeLocket(page)
    await waitField(page, 'memoryOpen', true, 15_000)

    // a second and a half in: one line at most
    await page.waitForTimeout(300)
    await tap(page, 'e')
    await waitField(page, 'memoryOpen', false, 15_000)

    const s = await state(page)
    expect(s.bag).toContain('locket')

    // and the gate still opens, because the bag is the authority
    await walkTo(page, -30.8)
    await waitField(page, 'doorOpen', true, 10_000)
  })

})
