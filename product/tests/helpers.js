// Shared helpers. Every test drives the game through window.__neo rather than
// through the clock, so a 24-second memory runs in milliseconds and the results
// are the same on every machine.

import { expect } from '@playwright/test'

/** Load the build and wait for the test surface to exist. */
export async function boot(page) {
  const errors = []
  page.on('pageerror', (e) => errors.push(String(e)))

  await page.goto('/')
  await page.waitForFunction(() => Boolean(window.__neo), null, { timeout: 30_000 })
  // one frame so the first state() call has something to report
  await page.evaluate(() => window.__neo.step(1 / 60, 1))

  expect(errors, 'the page threw on load').toEqual([])
  return errors
}

/** Read the whole state object. */
export async function state(page) {
  return page.evaluate(() => window.__neo.state())
}

/** Walk from a point up the alley into range of the cabinet. */
export async function walkToTheLocket(page) {
  await page.evaluate(() => {
    window.__neo.teleport(0, -19)
    window.__neo.step(1 / 60, 5)
    window.__neo.hold('KeyW', 1 / 60, 60)
  })
}

/** Walk into range and press F, since picking up is no longer automatic. */
export async function takeTheLocket(page) {
  await walkToTheLocket(page)
  await page.evaluate(() => window.__neo.step(1 / 60, 2))
  // the real path: dispatch F rather than calling the hook, so the key handler is tested
  await page.keyboard.press('f')
  await page.evaluate(() => window.__neo.step(1 / 60, 2))
}

/** Run the memory to the end and put it away. */
export async function finishMemory(page) {
  await page.evaluate(() => {
    window.__neo.step(0.1, 250)
    window.__neo.closeMemory()
    window.__neo.step(0.1, 10)
  })
}

/** Get to a point just south of the door. */
export async function approachDoor(page) {
  await page.evaluate(() => {
    window.__neo.teleport(0, -31)
    window.__neo.step(1 / 60, 5)
  })
}
