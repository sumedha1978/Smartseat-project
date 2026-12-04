// @ts-check
import { test, expect } from '@playwright/test';
import { login, HAS_CREDS } from './helpers/auth';

// ---------------------------------------------------------------------------
// AUTHENTICATED TESTS — full stack.
// These need the frontend (:3000) AND the Spring backend running, plus valid
// credentials supplied via SMARTSEAT_USER / SMARTSEAT_PASS (see helpers/auth.js).
// Without credentials the whole block skips itself so the suite stays green.
// ---------------------------------------------------------------------------

test.describe('Authenticated flows', () => {
  test.skip(
    !HAS_CREDS,
    'Set SMARTSEAT_USER and SMARTSEAT_PASS environment variables to run these.'
  );

  test.beforeEach(async ({ page }) => {
    await login(page);
  });

  test('login lands inside the app (session established)', async ({ page }) => {
    // login() already waited for the redirect off /login; confirm the app
    // chrome (sidebar) is present.
    await expect(page.getByRole('button', { name: 'Sign Out' })).toBeVisible();
  });

  test('dashboard shows the overall comfort card', async ({ page }) => {
    await page.goto('/dashboard');
    await expect(
      page.getByRole('heading', { name: /Smart Seating Systems Dashboard/i })
    ).toBeVisible();
    await expect(page.getByText('Overall Comfort').first()).toBeVisible();
  });

  test('seat management page loads', async ({ page }) => {
    await page.goto('/seat-management');
    await expect(
      page.getByRole('heading', { name: 'Seat Management' })
    ).toBeVisible();
    await expect(page.getByText('Seat List')).toBeVisible();
  });

  test('sidebar navigates between pages', async ({ page }) => {
    await page.goto('/dashboard');

    await page.getByRole('link', { name: 'Seat Management' }).click();
    await expect(page).toHaveURL(/\/seat-management$/);

    await page.getByRole('link', { name: 'Dashboard' }).click();
    await expect(page).toHaveURL(/\/dashboard$/);
  });

  test('sign out returns to the login page', async ({ page }) => {
    await page.goto('/dashboard');
    await page.getByRole('button', { name: 'Sign Out' }).click();
    await expect(page).toHaveURL(/\/login$/);
  });
});
