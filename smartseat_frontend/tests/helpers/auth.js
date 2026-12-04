// Shared login helper + test credentials for the SmartSeat web app.
//
// Credentials are read from environment variables so nothing secret is
// committed to the repo. Set them before running the authenticated tests:
//
//   PowerShell : $env:SMARTSEAT_USER="you@example.com"; $env:SMARTSEAT_PASS="yourPassword"
//   cmd.exe    : set SMARTSEAT_USER=you@example.com&& set SMARTSEAT_PASS=yourPassword
//   macOS/Linux: SMARTSEAT_USER=you@example.com SMARTSEAT_PASS=yourPassword npx playwright test
//
// If they are not set, the authenticated tests skip themselves automatically.

export const CREDS = {
  username: process.env.SMARTSEAT_USER || '',
  password: process.env.SMARTSEAT_PASS || '',
};

// True only when real credentials were supplied.
export const HAS_CREDS = Boolean(CREDS.username && CREDS.password);

/**
 * Logs in through the real UI and waits until the app leaves the /login page.
 * On success the app redirects to /dashboard (admin) or /users (operator).
 *
 * @param {import('@playwright/test').Page} page
 * @param {{username: string, password: string}} [creds]
 */
export async function login(page, creds = CREDS) {
  await page.goto('/login');
  await page.locator('#username').fill(creds.username);
  await page.locator('#password').fill(creds.password);
  await page.getByRole('button', { name: 'Sign In' }).click();

  await page.waitForURL((url) => !url.pathname.endsWith('/login'), {
    timeout: 15000,
  });
}
