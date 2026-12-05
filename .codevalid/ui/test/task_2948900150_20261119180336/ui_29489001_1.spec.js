import { test, expect } from '../../helpers/codevalid-test.js';

test('Signed-out visitor is sent to sign-in instead of the dashboard', async ({ page }) => {
  // Given: no session in localStorage (the app keeps its session there)
  await page.goto('/signin');
  await page.evaluate(() => { localStorage.removeItem('token'); localStorage.removeItem('user'); });

  // When: the visitor opens the dashboard
  await page.goto('/');

  // Then: the sign-in page is shown, no dashboard content
  await expect(page).toHaveURL(/\/signin$/);
  await expect(page.getByRole('heading', { name: 'Welcome Back' })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Sign In' })).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toHaveCount(0);
  await expect(page.getByRole('combobox')).toHaveCount(0);
  await expect(page.getByRole('heading', { name: /Registered Audience/ })).toHaveCount(0);
  console.log('CODEVALID_TEST_ASSERTION_OK:ui_29489001_1');
});
