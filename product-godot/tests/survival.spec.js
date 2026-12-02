import { test, expect, boot, state, tap, holdGame, walkToXZ } from './helpers.js'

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
  await page.evaluate((k) => window.__neoKeysSet(k), keys)
  try {
    await holdGame(page, seconds)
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

  // pace=1 for this test only: the harness default of 3 moves her 3 m per stepped chunk and
  // the alley has 8.4 m of runway before the bar at z -14, so she hit it inside the settle
  // window and the sample read 0.02 m. Pace is a test convenience, not gameplay, and every
  // assertion here is about the ratio and the stamina, not about how far she travels.
  test('shift runs 10% faster and costs stamina', async ({ page }) => {
    await boot(page, 'S2', '&pace=1')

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

  test('the bottle is picked up once and cannot be drunk twice', async ({ page }) => {
    await boot(page, 'S4')
    // the bottle sits by the shutters at x -3.05, z -8.6
    await walkToXZ(page, -3.05, -8.6)
    expect((await state(page)).usable).toBe('water')

    // F takes it out of the world: the prop is gone, so there is nothing left to pick up
    await tap(page, 'F')
    await page.waitForTimeout(400)
    expect((await state(page)).bag).toContain('water')
    expect((await state(page)).usable).not.toBe('water')

    // drink it through the bag, then the same slot must not pour a second bottle
    await tap(page, 'I')
    await page.waitForTimeout(500)
    const rects = await page.evaluate(() => window.__neo.bagRects)
    const bottle = rects.find((r) => r.id === 'water')
    expect(bottle).toBeTruthy()
    await page.mouse.click(bottle.x + bottle.w / 2, bottle.y + bottle.h / 2)
    await page.waitForTimeout(400)
    const once = (await stats(page)).t
    expect((await state(page)).bag).not.toContain('water')

    await page.mouse.click(bottle.x + bottle.w / 2, bottle.y + bottle.h / 2)
    await page.waitForTimeout(300)
    expect((await stats(page)).t).toBeLessThanOrEqual(once + 0.5)
  })

  test('F picks up into the bag, and a click in the bag uses it', async ({ page }) => {
    await boot(page, 'S8')
    await walkToXZ(page, -3.05, -8.6)
    expect((await state(page)).usable).toBe('water')

    // F only ever picks up now: the bottle must land in the bag, not be drunk on the spot
    const thirstBefore = (await stats(page)).t
    await tap(page, 'F')
    await page.waitForTimeout(400)
    expect((await state(page)).bag).toContain('water')
    expect((await stats(page)).t).toBeLessThan(thirstBefore + 5)

    // open the bag, click the item the build says is there
    await tap(page, 'I')
    await page.waitForTimeout(500)
    const rects = await page.evaluate(() => window.__neo.bagRects)
    const water = rects.find((r) => r.id === 'water')
    expect(water).toBeTruthy()

    const t0 = (await stats(page)).t
    await page.mouse.click(water.x + water.w / 2, water.y + water.h / 2)
    await page.waitForTimeout(500)
    const after = await state(page)
    expect(after.thirst).toBeGreaterThan(t0 + 15)     // +30, capped at 100
    expect(after.bag).not.toContain('water')          // spent, not carried
  })

  test('the fire is restable, and moving gets you up off it', async ({ page }) => {
    await boot(page, 'S5', '&pace=1')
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
    await boot(page, 'S6', '&pace=1')

    // straight under the first hole in the roof (voxel.gd HOLES: z -3.6)
    await walkToXZ(page, 0, -3.6)
    const under = await state(page)
    expect(under.exposed).toBe(false)
    expect(under.raining).toBe(false)

    // the coat on its hook at x -5.2, z -7.2: F lifts it off the hook, a click puts it on
    await walkToXZ(page, -4.6, -7.2)
    expect((await state(page)).usable).toBe('coat')
    await tap(page, 'F')
    await page.waitForTimeout(400)
    expect((await state(page)).bag).toContain('raincoat')
    expect((await state(page)).raincoat).toBe(false)   // carried, not yet worn

    await tap(page, 'I')
    await page.waitForTimeout(500)
    const rects = await page.evaluate(() => window.__neo.bagRects)
    const coat = rects.find((r) => r.id === 'raincoat')
    expect(coat).toBeTruthy()
    await page.mouse.click(coat.x + coat.w / 2, coat.y + coat.h / 2)
    await page.waitForTimeout(400)
    expect((await state(page)).raincoat).toBe(true)    // worn

    // clicking again takes it off again, which is what "unuse" means for a wearable
    await page.mouse.click(coat.x + coat.w / 2, coat.y + coat.h / 2)
    await page.waitForTimeout(400)
    expect((await state(page)).raincoat).toBe(false)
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
