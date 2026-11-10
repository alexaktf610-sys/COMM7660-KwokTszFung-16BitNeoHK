import { defineConfig, devices } from '@playwright/test'

// When SMOKE_URL is set the suite points at a build that is already being served —
// the CI artifact, or Pages after v0.2 — and no web server is started. Both modes use
// the same baseURL shape so the helpers work either way.
const SMOKE_URL = process.env.SMOKE_URL
const smokeBase = SMOKE_URL ? SMOKE_URL.replace(/index\.html.*$/, '') : null

// The Godot build. Unlike product/, there is nothing to bundle: build/web is the
// export, produced by the Godot CLI before this runs. The suite tests the artifact.
export default defineConfig({
  testDir: './tests',
  // the memory alone runs 22 s, and a full loop with the walk is about 35 here.
  // On a CI runner under software WebGL the same loop takes about two minutes — a boot
  // alone is 28 s against 3 here — so the timeout is set for the slow machine, not this
  // one. Four tests were failing on a 120 s limit while passing every assertion.
  timeout: 300_000,
  expect: { timeout: 20_000 },
  fullyParallel: false,
  // One retry everywhere, not only in CI. The suite runs against a software renderer
  // here too, and by the last specs the frame rate has degraded enough that a fixed
  // wait occasionally misses. The retry is for the renderer, not for the assertions.
  retries: 1,
  workers: 1,
  reporter: process.env.CI ? [['list'], ['html', { open: 'never' }]] : 'list',
  use: {
    baseURL: smokeBase || 'http://127.0.0.1:4174',
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
    launchOptions: {
      // no GPU on a runner: software WebGL is the only way this boots at all
      args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'],
    },
  },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }],
  webServer: SMOKE_URL
    ? undefined
    : {
        command: 'python3 -m http.server 4174 --bind 127.0.0.1 --directory build/web',
        url: 'http://127.0.0.1:4174/index.html',
        reuseExistingServer: !process.env.CI,
        timeout: 60_000,
      },
})
