import { defineConfig, devices } from '@playwright/test'

export default defineConfig({
  testDir: './tests',
  // the memory overlay runs 24 s of story, so a full loop is not quick
  timeout: 90_000,
  expect: { timeout: 10_000 },
  fullyParallel: true,
  retries: process.env.CI ? 1 : 0,
  workers: 1,
  reporter: process.env.CI ? [['list'], ['html', { open: 'never' }]] : 'list',
  use: {
    baseURL: 'http://127.0.0.1:4173',
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
  },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }],
  // the smoke suite runs against a deployed URL and has no dist/ to serve
  webServer: process.env.SMOKE_URL
    ? undefined
    : {
        // build first: `npm run preview` serves dist/, so without this a local
        // `npm test` silently validates the previous bundle. CI builds separately,
        // and rebuilding here costs half a second.
        command: 'npm run build && npm run preview',
        url: 'http://127.0.0.1:4173',
        reuseExistingServer: !process.env.CI,
        timeout: 120_000,
      },
})
