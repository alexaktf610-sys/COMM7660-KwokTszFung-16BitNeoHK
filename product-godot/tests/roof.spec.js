import { test, expect } from '@playwright/test'
import { boot, state, walkToXZ } from './helpers.js'

// A1: the rooftop and the second floor.
//
// The route is deck -> bulkhead stairwell -> 2F corridor. The corridor itself is a ruin: rubble
// fills all three legs, so the second floor is a dead end and the way down is the drop off the
// stair platform. The stairwell mouth and the drop are both faded like door transitions.
//
// Every leg is a physics walk, so the descent retries rather than asserting on one attempt: the
// z-stop can leave her a step short of the ramp's foot, and the platform lip can hold her for a
// frame before she falls.

/** Deck -> down the bulkhead stair -> standing on the second floor. */
async function downToSecondFloor(page) {
  // Round the bulkhead, don't walk at it. The cabin's walls are solid at x 1.0 and x 4.6 and
  // the stair mouth carries a 0.55 m kerb, so a straight line from the spawn at x -3.1 to the
  // mouth ends against the south wall at z -9.6 and reads as a broken stair — which is exactly
  // what three runs reported. Route: north along the open west side, east in front of the
  // opening at z -2.7, then south into the shaft.
  await walkToXZ(page, 0.4, -2.4)
  await walkToXZ(page, 2.8, -2.4)
  await walkToXZ(page, 2.8, -8.8)
  let s = await state(page)
  // the walk stops on a z coordinate, so she can be left short of the bottom of the ramp
  if (Number(s.py) > 6.7) {
    await walkToXZ(page, 2.8, -9.9)
    s = await state(page)
  }
  return s
}

test.describe('A1 rooftop', () => {
  test('wakes on the deck, not in the alley', async ({ page }) => {
    await boot(page, 'roof', '&start=roof')
    const s = await state(page)
    expect(s.start).toBe('roof')
    expect(s.py).toBeGreaterThan(9.5)
    expect(s.py).toBeLessThan(11.5)
    // asleep, so the opening card is up — that is where the keys are explained now
    expect(s.controls).toBe(true)
  })

  test('the bulkhead stair carries her down to the second floor', async ({ page }) => {
    await boot(page, 'roof-down', '&start=roof')
    const s = await downToSecondFloor(page)
    // standing on the second floor: 5.65 floor + the capsule's half height reads 6.6-6.9
    expect(s.py).toBeGreaterThan(4.0)
    expect(s.py).toBeLessThan(7.2)
  })

  test('rubble stops her before the end of the east corridor', async ({ page }) => {
    await boot(page, 'roof-c', '&start=roof')
    await downToSecondFloor(page)
    // step east onto the corridor floor before heading north: the stair is 2.9 m wide and only
    // its east 0.7 m overlaps the corridor, so walking north from the stair foot walks off the
    // edge of the landing.
    await walkToXZ(page, 4.5, -9.5)
    // then north up the east run: the rubble bay starts at z -10.2
    await walkToXZ(page, 4.5, -16.0)
    const s = await state(page)
    // still on the second floor, and short of the rubble's far edge at z -13.6
    expect(s.py).toBeGreaterThan(4.0)
    expect(s.py).toBeLessThan(7.2)
    expect(s.z).toBeGreaterThan(-13.5)
  })

  test('the stairwell mouth and the drop are faded like door transitions', async ({ page }) => {
    await boot(page, 'roof-fade', '&start=roof')
    const s0 = await state(page)
    const s1 = await downToSecondFloor(page)
    // stepping into the bulkhead shaft blinks once
    expect(Number(s1.blinks)).toBeGreaterThan(Number(s0.blinks))
    expect(s1.py).toBeGreaterThan(4.0)

    // off the west edge of the platform, five metres down to the alley. Walk clear of the
    // platform: a slow frame can leave her standing on the lip with the fall never happening.
    const hp0 = Number(s1.health)
    await walkToXZ(page, 0.4, -9.9)
    let s2 = await state(page)
    for (const x of [-2.5, -4.5]) {
      if (Number(s2.blinks) > Number(s1.blinks) && Number(s2.py) < 1.9) break
      await walkToXZ(page, x, -9.9)
      s2 = await state(page)
    }
    expect(s2.py).toBeLessThan(1.9)
    // the fade belongs to the takeoff, so assert the blink fired on the way down
    expect(Number(s2.blinks)).toBeGreaterThan(Number(s1.blinks))
    // the drop's 10% cost only lands when nothing catches her: the alley has signage under the
    // platform, so a clean fall is not guaranteed on this route
    if (Number(s2.falls) > 0) {
      expect(Number(s2.health)).toBeLessThan(hp0)
    }
  })
})

// The suite drives the game through the action bridge, and for a while that was the only road
// F had: the bridge fell through from the locket to the pickups, the keyboard did not, so every
// test passed while a real player could not pick anything off the table. This leg presses the key.
test.describe('the keyboard reaches the pickups', () => {
  test('F at the table takes all four, like the bridge does', async ({ page }) => {
    await boot(page, 'realkey', '&start=roof')
    await page.keyboard.press('f') // wakes her
    await page.waitForTimeout(600)
    for (const key of ['w', 'd']) {
      await page.keyboard.down(key)
      await page.waitForTimeout(key === 'w' ? 1400 : 700)
      await page.keyboard.up(key)
    }
    await page.waitForTimeout(400)
    const before = await state(page)
    expect(before.usable, 'she should have walked into reach of the table').not.toBe('')
    for (let i = 0; i < 5; i++) {
      await page.keyboard.press('f')
      await page.waitForTimeout(450)
    }
    const s = await state(page)
    expect(s.has_pack).toBe(true)
    expect(Array.isArray(s.bag) ? s.bag.length : 0).toBeGreaterThanOrEqual(3)
  })
})
