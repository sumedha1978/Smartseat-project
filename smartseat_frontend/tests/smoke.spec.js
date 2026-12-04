// @ts-check
import { test, expect } from '@playwright/test';

// ---------------------------------------------------------------------------
// SMOKE TESTS — frontend only.
// These need ONLY the Vite dev server running (npm run dev on :3000).
// They do NOT require the Spring backend or any credentials, so they are the
// fastest way to confirm the app boots and the route guards behave.
// ---------------------------------------------------------------------------

test.describe('Login page & route guards', () => {
  test('login page renders all fields', async ({ page }) => {
    await page.goto('/login');

    await expect(page.getByText('SmartSeat', { exact: true })).toBeVisible();
    await expect(page.getByText('Sign in to your account')).toBeVisible();
    await expect(page.locator('#username')).toBeVisible();
    await expect(page.locator('#password')).toBeVisible();
    await expect(page.getByRole('button', { name: 'Sign In' })).toBeVisible();
  });

  test('empty form does not submit (required fields block it)', async ({ page }) => {
    await page.goto('/login');
    await page.getByRole('button', { name: 'Sign In' }).click();

    // Native HTML validation stops the submit, so we stay on /login and the
    // username field reports itself invalid.
    await expect(page).toHaveURL(/\/login$/);
    const usernameInvalid = await page
      .locator('#username')
      .evaluate((el) => !(/** @type {HTMLInputElement} */ (el)).validity.valid);
    expect(usernameInvalid).toBe(true);
  });

  test('protected page redirects to /login when logged out', async ({ page }) => {
    await page.goto('/dashboard');
    await expect(page).toHaveURL(/\/login$/);
  });

  test('unknown route redirects to /login when logged out', async ({ page }) => {
    await page.goto('/this-route-does-not-exist');
    await expect(page).toHaveURL(/\/login$/);
  });

  test('wrong credentials surface an error and stay on /login', async ({ page }) => {
    await page.goto('/login');
    await page.locator('#username').fill('nobody@example.com');
    await page.locator('#password').fill('definitely-wrong-password');
    await page.getByRole('button', { name: 'Sign In' }).click();

    // A 401 from the backend (or a network error if the backend is down) both
    // surface a visible error message; either way we must not be logged in.
    await expect(
      page.getByText(/invalid|failed|error|incorrect|network/i).first()
    ).toBeVisible({ timeout: 15000 });
    await expect(page).toHaveURL(/\/login$/);
  });
});
