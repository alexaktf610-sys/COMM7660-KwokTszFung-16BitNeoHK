import { test, expect, boot, state, tap, walkToXZ } from './helpers.js'
import { BUDGET } from './budget.js'

// The four survival values and the rules that move them.
//
// Every duration here is measured in *game* seconds off the bridge's own clock (`s.t`),
// because 1% of thirst is 60 s of game time and that is anywhere from one to six minutes
// of wall clock depending on the machine.
//
// Weather is "clear" for now: the acid-rain rule and the raincoat are in the build, gated
// on a weather value, and are asserted as *off* rather than deleted. When a scenario turns
// the rain on, the rule is already wired to the roof and to the coat.

const stats = async (page) => {
  const s = await state(page)
  return { ...s, h: s.health, t: s.thirst, st: s.stamina, e: s.energy, clock: s.t }
}

/** Hold keys until the game clock has advanced by `seconds`, then release. */
async function holdGameSeconds(page, keys, seconds) {
  const t0 = (await state(page)).t
  await page.evaluate((k) => window.__neoKeysSet(k), keys)
  try {
    await page.waitForFunction(
      ([start, span]) => window.__neo.t - start >= span, [t0, seconds],
      { timeout: BUDGET.leg },
    )
  } finally {
    await page.evaluate(() => window.__neoKeysSet(''))
  }
}

test.describe('survival', () => {
  test('starts at 80 health, 80 thirst, and full stamina and energy', async ({ page }) => {
    await boot(page, 'S1')
    const s = await stats(page)
    expect(s.h).toBeCloseTo(80, 0)
    expect(s.t).toBeGreaterThan(78)
    expect(s.t).toBeLessThanOrEqual(80)
    expect(s.st).toBeCloseTo(100, 0)
    expect(s.e).toBeGreaterThan(98)
    expect(s.dead).toBe(false)
    expect(s.weather).toBe('clear')
    expect(s.raining).toBe(false)
  })

  test('shift runs 10% faster and costs stamina', async ({ page }) => {
    await boot(page, 'S2')

    // Speed measured in-page, over a window that starts after the acceleration, once with
    // the walk and once with the run. Two earlier versions of this test were wrong and both
    // looked like a product bug: measuring from a stop compared a cold walk against a warm
    // run (ratio 0.995), and the run leg was pointed north into the beam (ratio 0).
    //
    // The run leg goes *south*, away from the barrier, so 1 s of it has room to happen in.
    const sample = (keys) => page.evaluate(async (k) => {
      window.__neoKeysSet(k)
      await new Promise((r) => setTimeout(r, 450))     // discard acceleration
      const a = { z: window.__neo.z, t: window.__neo.t }
      await new Promise((r) => setTimeout(r, 600))
      const c = { z: window.__neo.z, t: window.__neo.t, run: window.__neo.running, st: window.__neo.stamina }
      window.__neoKeysSet('')
      await new Promise((r) => setTimeout(r, 200))
      return { v: Math.abs(a.z - c.z) / Math.max(c.t - a.t, 0.001), run: c.run, st: c.st }
    }, keys)

    const walk = await sample('w')
    expect(walk.v).toBeGreaterThan(1.0)
    expect(walk.run).toBe(false)

    const run = await sample('s,shift')
    expect(run.run).toBe(true)
    expect(run.v / walk.v).toBeGreaterThan(1.04)
    expect(run.v / walk.v).toBeLessThan(1.18)
    expect(run.st).toBeLessThan(95)
  })

  test('a jump costs stamina and stamina comes back on its own', async ({ page }) => {
    await boot(page, 'S3')
    const before = (await stats(page)).st
    await tap(page, 'Space')
    const justAfter = (await stats(page)).st
    expect(justAfter).toBeLessThan(before - 4)

    // regeneration: no sprinting, so it climbs again
    await holdGameSeconds(page, '', 2.5)
    expect((await stats(page)).st).toBeGreaterThan(justAfter)
  })

  test('water restores thirst, and the bottle is used once', async ({ page }) => {
    await boot(page, 'S4')
    // the bottle sits by the shutters at x -3.05, z -8.6
    await walkToXZ(page, -3.05, -8.6)
    expect((await state(page)).usable).toBe('water')

    const t0 = (await stats(page)).t
    await tap(page, 'F')
    await page.waitForTimeout(400)
    const after = await state(page)
    expect(after.thirst).toBeGreaterThan(t0 + 20)   // +30, minus what draining took
    expect(after.usable).not.toBe('water')          // it does not refill forever
  })

  test('the fire is restable, and moving gets you up off it', async ({ page }) => {
    await boot(page, 'S5')
    await walkToXZ(page, 3.9, -6.4)
    expect((await state(page)).usable).toBe('fire')

    await tap(page, 'F')
    await page.waitForTimeout(400)
    expect((await state(page)).resting).toBe(true)

    // energy is already full, so assert the other half of resting: health comes back
    const h0 = (await stats(page)).h
    await holdGameSeconds(page, '', 2.0)
    expect((await stats(page)).h).toBeGreaterThan(h0)   // +2.5 %/s at the fire
    expect((await stats(page)).e).toBeGreaterThanOrEqual(99)

    await holdGameSeconds(page, 'w', 0.5)
    await page.waitForTimeout(300)
    expect((await state(page)).resting).toBe(false)     // and moving gets you up
  })

  test('weather is clear, so nothing is exposed, and a coat can still be worn', async ({ page }) => {
    await boot(page, 'S6')

    // straight under the first hole in the roof (voxel.gd HOLES: z -3.6)
    await walkToXZ(page, 0, -3.6)
    const under = await state(page)
    expect(under.exposed).toBe(false)
    expect(under.raining).toBe(false)

    // the coat on its hook at x -5.2, z -7.2
    await walkToXZ(page, -4.6, -7.2)
    expect((await state(page)).usable).toBe('coat')
    await tap(page, 'F')
    await page.waitForTimeout(400)
    expect((await state(page)).raincoat).toBe(true)
  })

  test('reaching zero health offers a restart, and R revives at the checkpoint', async ({ page }) => {
    await boot(page, 'S7')
    for (let i = 0; i < 5; i++) await tap(page, 'hurt')     // 5 x 20% from 80
    await page.waitForTimeout(500)

    const dead = await state(page)
    expect(dead.dead).toBe(true)
    expect(dead.health).toBe(0)

    await tap(page, 'R')
    await page.waitForTimeout(800)
    const back = await stats(page)
    expect(back.dead).toBe(false)
    expect(back.h).toBeCloseTo(80, 0)
    expect(back.st).toBeCloseTo(100, 0)
  })
})
