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
  // The memory alone runs 22 s, and a full loop with the walk is about 35 here. On a CI
  // runner under software WebGL the same loop takes considerably longer, and the worst
  // runner measured clocks 0.04x — a full run there is 35 s of game time, which is 25 min
  // of wall clock. This is a per-test ceiling, so it has to clear the slowest test on the
  // slowest machine measured: bag and events were being killed at 5.2 min (#34) with every
  // individual wait still having budget left. maxFailures keeps a wedged page from burning
  // the whole job.
  timeout: 1_800_000,
  expect: { timeout: 60_000 },
  fullyParallel: false,
  // Stop after three failures.
  //
  // A red run used to burn its whole budget and print nothing: #20 sat 67.3 minutes in
  // "test the build" and was cancelled, which made a broken suite indistinguishable from
  // a hung process — the same misreading cost two runs before that. Three failures plus a
  // retry is ~30 minutes at worst, and it arrives with a summary attached.
  maxFailures: 3,
  // One retry in CI, none here. The harness is deterministic now — the page drives the
  // keys, so a release costs a physics tick instead of a CDP round trip — and a local
  // retry would only hide a real flake while doubling the cost of every red run. The
  // runner keeps one retry for renderer noise it cannot control.
  retries: process.env.CI ? 1 : 0,
  // One worker, deliberately. Six parallel Chromiums under software WebGL exhausted the
  // process limit on this Mac (`spawn Unknown system error -88`) and the renders starve
  // each other anyway, so there is nothing to win by parallelising a GPU-bound suite on
  // a CPU rasteriser. It also means one slow test blocks the other 22 — which is why
  // maxFailures matters more here than it would in a parallel suite.
  workers: 1,
  reporter: process.env.CI ? [['list'], ['html', { open: 'never' }]] : 'list',
  use: {
    baseURL: smokeBase || 'http://127.0.0.1:4174',
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
    launchOptions: {
      // no GPU on a runner: software WebGL is the only way this boots at all
      args: [
        '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader',
        // Headless Chromium refuses to start an <audio> element without a user gesture,
        // and `__neoPress` is synthetic — it delivers an InputEventKey to the game but is
        // not a gesture, so the music never began and two audio tests failed on the runner
        // while passing locally. This is a browser policy, not game behaviour: the pilot
        // build is started by a real keypress and needs no flag.
        '--autoplay-policy=no-user-gesture-required',
        // Containers give /dev/shm 64 MB by default, and Chromium writes its shared memory
        // there. A 178 MB scene plus a 960x540 canvas overflows it and the renderer is killed
        // with "Target page, context or browser has been closed" — no console error, no wasm
        // fault, just a closed page. That is what ended shard 3 of run #61 after 85 minutes.
        '--disable-dev-shm-usage',
      ],
    },
  },
  projects: [{
    name: 'chromium',
    use: {
      ...devices['Desktop Chrome'],
      // 960 x 540, not the 1280 x 720 default: 44 % of the pixels.
      //
      // The suite asserts published state, not pixels, and the only thing this costs is
      // screenshot fidelity in a failure report. What it buys is headroom: on the runner
      // the voxel build renders at roughly a fifth of real time, and #23 and #25 both
      // wedged the page outright — the last screencast frame shows the alley rendering
      // normally and the next `keyboard.down` never returns, with no console error and no
      // wasm fault. Fill rate is the one knob here that reduces every frame's cost without
      // changing a single thing the tests check.
      viewport: { width: 960, height: 540 },
    },
  }],
  webServer: SMOKE_URL
    ? undefined
    : {
        command: 'python3 -m http.server 4174 --bind 127.0.0.1 --directory build/web',
        url: 'http://127.0.0.1:4174/index.html',
        reuseExistingServer: !process.env.CI,
        timeout: 60_000,
      },
})
