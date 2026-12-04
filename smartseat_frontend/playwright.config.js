// @ts-check
import { defineConfig, devices } from '@playwright/test';

/**
 * Playwright config for the SmartSeat web app.
 * @see https://playwright.dev/docs/test-configuration
 */
export default defineConfig({
  testDir: './tests',
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 0,
  workers: process.env.CI ? 1 : undefined,
  reporter: 'html',

  use: {
    // All page.goto('/...') calls resolve against this. Matches vite.config.mjs
    // (server.port = 3000). Override with:  BASE_URL=http://host:port npx playwright test
    baseURL: process.env.BASE_URL || 'http://localhost:3000',

    // Capture a trace on the first retry so failures are easy to debug
    // (open it with:  npx playwright show-trace).
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
  },

  projects: [
    {
      name: 'chromium',
      use: { ...devices['Desktop Chrome'] },
    },
    // Firefox / WebKit are available too — uncomment after installing them with
    // `npx playwright install firefox webkit`:
    // { name: 'firefox', use: { ...devices['Desktop Firefox'] } },
    // { name: 'webkit',  use: { ...devices['Desktop Safari'] } },
  ],

  /**
   * Auto-start the Vite dev server before the tests and reuse it if you already
   * have `npm run dev` running. NOTE: this only starts the FRONTEND — the Spring
   * backend (port 7000) must be started separately for the authenticated tests.
   */
  webServer: {
    command: 'npm run dev',
    url: 'http://localhost:3000',
    reuseExistingServer: !process.env.CI,
    timeout: 120 * 1000,
  },
});
