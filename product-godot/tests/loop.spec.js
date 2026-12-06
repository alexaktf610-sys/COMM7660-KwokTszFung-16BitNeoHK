import { BUDGET } from './budget.js'
import {
  test, expect, boot, state, tap, walkTo, waitField, waitLine, logEvents, waitGame, driveUntil,
  WALL_Z, RELIC_Z, walkUntil, strafeTo, takeLocket, crossWall, center
} from './helpers.js'

// This file plays the whole level in one test, and it is the only one that does. Boot alone
// is 1.4 s here and 24 s on the runner — a 15x multiplier — so 35 s of game time is about
// nine minutes of wall clock there, against a 300 s default that then fires *during* a
// page call and reads exactly like a wedged browser (#28, #29). Fifteen minutes, and the
// 90-minute job cap still holds.
// no retry: this is the slowest test in the suite and a retry doubles its cost
test.describe.configure({ timeout: BUDGET.fullRun, retries: 0 })

test.describe('the core loop', () => {
  test('runs from spawn to the far side', async ({ page }) => {
    await boot(page, 'L1', '&noworld=1')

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
    await center(page, 0)
    await walkTo(page, -30.8)
    await waitField(page, 'doorOpen', true, 10_000)
    // `ended` marks leaving the block into the town (x > 62), not the alley door — this test
    // used to wait for it here and so waited for something the door no longer does.
    //
    // Getting through is worth retrying rather than asserting on the first attempt: the
    // doorway is narrow, and a straight line sometimes stops on the threshold. Centre first,
    // then straight, then a funnel that leans away from the near jamb — the same shape as
    // passTheDoor, but keyed on z, because z is what "through" means here.
    await center(page, 0)
    let through = await driveUntil(page, 'w', () => window.__neo.z < -31.2, null, BUDGET.leg)
    if (!through) through = await driveUntil(page, 'wa', () => window.__neo.z < -31.2, null, BUDGET.leg)
    if (!through) through = await driveUntil(page, 'wd', () => window.__neo.z < -31.2, null, BUDGET.leg)

    const end = await state(page)
    expect(through, 'she should get through the doorway').toBe(true)
    expect(end.z, 'she should be through the doorway, not standing in it').toBeLessThan(-31.2)

    // The bug this catches is the doorway ending the run and freezing her on the step, so the
    // assertion is the state that did it — not a movement probe, which needs frames this
    // software-rendered page does not reliably produce.
    expect(end.ended, 'the doorway must not end the run').toBe(false)
    expect(end.bag).toContain('locket')
    // 'leave' was the objective while she could only reach the threshold. She crosses now, so
    // the guidance has already moved on to 'garden' by the time this reads it; both are correct
    // at a point on either side of the doorway.
    expect(['leave', 'garden']).toContain(end.objective)

    // and it keeps publishing after the ending: a frozen snapshot is indistinguishable
    // from a run that never finished
    await page.waitForTimeout(700)
    expect((await state(page)).t).toBeGreaterThan(end.t)
  })

  test('the memory can be dismissed at the first line', async ({ page }) => {
    await boot(page, 'L2', '&noworld=1')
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
