import { test, expect } from '../../helpers/codevalid-test.js';

test('Unauthenticated visitor cannot access the dashboard', async ({ page }) => {
  // Given: no session (clear any stored token)
  await page.goto('/signin');
  await page.evaluate(() => { localStorage.removeItem('user'); localStorage.removeItem('token'); });

  // When: navigate to the dashboard
  await page.goto('/');

  // Then: redirected to sign-in, no events or registrations shown
  await expect(page).toHaveURL(/\/signin$/);
  await expect(page.getByRole('button', { name: 'Sign In' })).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toHaveCount(0);
  await expect(page.getByRole('combobox')).toHaveCount(0);
  await expect(page.getByText('Registered Audience')).toHaveCount(0);
  await expect(page.getByRole('table')).toHaveCount(0);
  console.log('CODEVALID_TEST_ASSERTION_OK:api_29489001_7');
});
